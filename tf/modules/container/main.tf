terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "2.15.0"
    }
  }
}

variable "service" {}
variable "environment" {}
variable "vault_addr" {}
variable "vault_username" {}
variable "vault_password" { sensitive = true }
variable "network" {}
variable "frontend_port" {
  type        = number
  default     = 0
  description = "Port to expose for frontend service only. 0 = no port mapping"
}

# This input is used only to enforce dependency ordering from service modules.
variable "dependency_token" {
  type        = string
  description = "Dependency wiring from service module"
  default     = ""  
}

locals {
  is_frontend = var.service == "frontend"
}

resource "docker_container" "this" {
  image = local.is_frontend ? (
    var.environment == "production" ? "docker.io/nginx:1.22.0-alpine" : "docker.io/nginx:latest"
  ) : "form3tech-oss/platformtest-${var.service}"

  name = "${var.service}_${var.environment}"

  env = local.is_frontend ? [] : [
    "VAULT_ADDR=${var.vault_addr}",
    "VAULT_USERNAME=${var.vault_username}",
    "VAULT_PASSWORD=${var.vault_password}",
    "ENVIRONMENT=${var.environment}"
  ]

  dynamic "ports" {
    for_each = local.is_frontend && var.frontend_port > 0 ? [1] : []
    content {
      internal = 80
      external = var.frontend_port
    }
  }

  networks_advanced {
    name = var.network
  }
}
