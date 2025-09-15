locals {
  vault_providers = {
    for env in var.environments :
    env => {
      address = var.vault_addresses[env]
      token   = var.vault_tokens[env]
    }
  }
}
