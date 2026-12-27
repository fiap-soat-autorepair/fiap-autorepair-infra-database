# As connection strings vão para o Key Vault compartilhado, de onde o deploy da API (ticket 52)
# e a Function App (Key Vault reference) as leem. Nada disso passa por segredo do GitHub.

data "azurerm_key_vault" "shared" {
  name                = var.key_vault_name
  resource_group_name = var.shared_resource_group_name
}

locals {
  server_fqdn = azurerm_mssql_server.main.fully_qualified_domain_name

  # Timeout de 60 s: o banco free pausa quando ocioso e leva até ~1 min para voltar.
  connection_strings = merge([
    for env in var.environments : {
      "${env}-sql-admin-connection-string" = "Server=tcp:${local.server_fqdn},1433;Database=${var.prefix}_${env};User Id=${azurerm_mssql_server.main.administrator_login};Password=${random_password.admin.result};Encrypt=True;TrustServerCertificate=False;Connection Timeout=60;"
      "${env}-sql-api-connection-string"   = "Server=tcp:${local.server_fqdn},1433;Database=${var.prefix}_${env};User Id=${local.api_user};Password=${random_password.api[env].result};Encrypt=True;TrustServerCertificate=False;Connection Timeout=60;"
      "${env}-sql-auth-connection-string"  = "Server=tcp:${local.server_fqdn},1433;Database=${var.prefix}_${env};User Id=${local.auth_user};Password=${random_password.auth[env].result};Encrypt=True;TrustServerCertificate=False;Connection Timeout=60;"
    }
  ]...)
}

resource "azurerm_key_vault_secret" "connection_string" {
  for_each = nonsensitive(toset(keys(local.connection_strings)))

  name         = each.key
  value        = local.connection_strings[each.key]
  key_vault_id = data.azurerm_key_vault.shared.id
  content_type = "text/plain"
}
