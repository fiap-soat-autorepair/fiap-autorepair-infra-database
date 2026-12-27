# Senhas dos usuários de cada banco. Os usuários em si são criados pelo pipeline depois do apply
# (scripts/create-app-users.sql), porque o Terraform não fala SQL.
#
# - <prefix>_api: leitura e escrita em todas as tabelas, sem DDL. Usado pela API em execução.
# - <prefix>_auth: nenhuma permissão aqui. O SELECT em dbo.Customers (só Id, Document e IsActive)
#   é concedido pelo db/init.sql da API, que é dono do schema.
# O schema é aplicado com o login de administrador, só pelo pipeline de deploy da API.

locals {
  api_user  = "${var.prefix}_api"
  auth_user = "${var.prefix}_auth"
}

resource "random_password" "api" {
  for_each = var.environments

  length      = 32
  special     = false
  min_upper   = 2
  min_lower   = 2
  min_numeric = 2
}

resource "random_password" "auth" {
  for_each = var.environments

  length      = 32
  special     = false
  min_upper   = 2
  min_lower   = 2
  min_numeric = 2
}
