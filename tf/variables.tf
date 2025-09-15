variable "environments" {
  description = "List of environments to create"
  type        = list(string)
  default     = ["development", "production", "staging"]
}

variable "services" {
  description = "List of microservices to configure"
  type        = list(string)
  default     = ["account", "gateway", "payment"]
}

variable "vault_addresses" {
  description = "Vault addresses per environment"
  type        = map(string)
}

variable "vault_tokens" {
  description = "Vault tokens per environment (store securely)"
  type        = map(string)
  sensitive   = true
}

variable "vault_networks" {
  description = "Docker network names per environment"
  type        = map(string)
}

variable "vault_passwords" {
  description = "Map of user passwords for each service/env combination"
  type        = map(string)
  sensitive   = true
}

variable "db_passwords" {
  description = "Map of database passwords for each service/env combination"
  type        = map(string)
  sensitive   = true
}
