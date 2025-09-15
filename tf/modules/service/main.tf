terraform {
  required_providers {
    vault = {
      source  = "hashicorp/vault"
      version = "3.0.1"
    }
  }
}

variable "service" {}
variable "environment" {}
variable "db_password" { sensitive = true }
variable "user_password" { sensitive = true }

resource "vault_generic_secret" "this" {
  path = "secret/${var.environment}/${var.service}"
  data_json = jsonencode({
    db_user     = var.service
    db_password = var.db_password
  })
}

resource "vault_policy" "this" {
  name   = "${var.service}-${var.environment}"
  policy = <<EOT
path "secret/data/${var.environment}/${var.service}" {
  capabilities = ["list", "read"]
}
EOT
}

resource "vault_generic_endpoint" "this" {
  path                 = "auth/userpass/users/${var.service}-${var.environment}"
  ignore_absent_fields = true
  data_json = jsonencode({
    policies = ["${var.service}-${var.environment}"],
    password = var.user_password
  })
}

output "ready_ids" {
  value = [
    vault_generic_secret.this.id,
    vault_policy.this.id,
    vault_generic_endpoint.this.id,
  ]
}
