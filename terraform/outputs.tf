output "resource_group_name" {
  value = azurerm_resource_group.data.name
}

output "server_name" {
  value = azurerm_mssql_server.main.name
}

output "server_fqdn" {
  value = azurerm_mssql_server.main.fully_qualified_domain_name
}

output "database_names" {
  value = { for env, database in azapi_resource.database : env => database.name }
}

# Lido pelo job que cria os usuários (terraform output -json), nunca impresso no log.
output "app_users" {
  sensitive = true
  value = {
    for env in var.environments : env => {
      database         = "${var.prefix}_${env}"
      admin_connection = local.connection_strings["${env}-sql-admin-connection-string"]
      api_user         = local.api_user
      api_password     = random_password.api[env].result
      auth_user        = local.auth_user
      auth_password    = random_password.auth[env].result
    }
  }
}
