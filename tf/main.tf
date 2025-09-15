terraform {
  required_version = ">= 1.0.7"
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "2.15.0"
    }
    vault = {
      source  = "hashicorp/vault"
      version = "3.0.1"
    }
  }
}

# Vault providers per environment
provider "vault" {
  alias   = "vault_dev"
  address = local.vault_providers["development"].address
  token   = local.vault_providers["development"].token
}

provider "vault" {
  alias   = "vault_prod"
  address = local.vault_providers["production"].address
  token   = local.vault_providers["production"].token
}

provider "vault" {
  alias   = "vault_staging"
  address = local.vault_providers["staging"].address
  token   = local.vault_providers["staging"].token
}

# Service config in Vault
module "services_dev" {
  for_each      = toset(var.services)
  source        = "./modules/service"
  service       = each.key
  environment   = "development"
  db_password   = var.db_passwords["${each.key}-development"]
  user_password = var.vault_passwords["${each.key}-development"]
  providers     = { vault = vault.vault_dev }
}

module "services_prod" {
  for_each      = toset(var.services)
  source        = "./modules/service"
  service       = each.key
  environment   = "production"
  db_password   = var.db_passwords["${each.key}-production"]
  user_password = var.vault_passwords["${each.key}-production"]
  providers     = { vault = vault.vault_prod }
}

module "services_staging" {
  for_each      = toset(var.services)
  source        = "./modules/service"
  service       = each.key
  environment   = "staging"
  db_password   = var.db_passwords["${each.key}-staging"]
  user_password = var.vault_passwords["${each.key}-staging"]
  providers     = { vault = vault.vault_staging }
}

# App containers (depend on Vault service modules via data flow)
module "containers" {
  for_each = { for combo in setproduct(var.services, var.environments) : "${combo[0]}-${combo[1]}" => combo }
  source   = "./modules/container"

  service        = each.value[0]
  environment    = each.value[1]
  network        = var.vault_networks[each.value[1]]
  vault_addr     = var.vault_addresses[each.value[1]]
  vault_username = "${each.value[0]}-${each.value[1]}"
  vault_password = var.vault_passwords["${each.value[0]}-${each.value[1]}"]

  # force ordering: wait for users/policies/secrets to exist
  dependency_token = (
    each.value[1] == "development" ? join(",", module.services_dev[each.value[0]].ready_ids) :
    each.value[1] == "production" ? join(",", module.services_prod[each.value[0]].ready_ids) :
    join(",", module.services_staging[each.value[0]].ready_ids)
  )
}

# Frontend containers (no Vault dependency)
module "frontend" {
  for_each = toset(var.environments)
  source   = "./modules/container"

  service        = "frontend"
  environment    = each.value
  network        = var.vault_networks[each.value]
  vault_addr     = ""
  vault_username = ""
  vault_password = ""

  frontend_port = (
    each.value == "production" ? 4081 :
    each.value == "staging" ? 4082 : 4080
  )
}
