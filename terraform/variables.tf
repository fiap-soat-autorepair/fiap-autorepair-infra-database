variable "location" {
  description = "Região dos recursos."
  type        = string
  default     = "brazilsouth"
}

variable "prefix" {
  description = "Prefixo dos nomes dos recursos."
  type        = string
  default     = "autorepair"
}

variable "environments" {
  description = "Ambientes que ganham um banco próprio no mesmo servidor."
  type        = set(string)
  default     = ["hom", "prod"]
}

variable "shared_resource_group_name" {
  description = "Resource group criado pelo bootstrap, onde fica o Key Vault compartilhado."
  type        = string
}

variable "key_vault_name" {
  description = "Key Vault compartilhado criado pelo bootstrap. Recebe as connection strings."
  type        = string
}

variable "admin_ip" {
  description = "IP opcional liberado no firewall do servidor, para acessar o banco de fora da Azure. Vazio não cria a regra."
  type        = string
  default     = ""
}
