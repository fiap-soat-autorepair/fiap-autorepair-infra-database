resource "azurerm_resource_group" "data" {
  name     = "rg-${var.prefix}-data"
  location = var.location
}

# O nome do servidor é global na Azure (vira <nome>.database.windows.net), por isso o sufixo.
resource "random_string" "server_suffix" {
  length  = 6
  special = false
  upper   = false
}

resource "random_password" "admin" {
  length      = 32
  special     = false
  min_upper   = 2
  min_lower   = 2
  min_numeric = 2
}

resource "azurerm_mssql_server" "main" {
  name                          = "sql-${var.prefix}-${random_string.server_suffix.result}"
  resource_group_name           = azurerm_resource_group.data.name
  location                      = azurerm_resource_group.data.location
  version                       = "12.0"
  administrator_login           = "${var.prefix}admin"
  administrator_login_password  = random_password.admin.result
  minimum_tls_version           = "1.2"
  public_network_access_enabled = true

  identity {
    type = "SystemAssigned"
  }
}

# Oferta gratuita: serverless, pausa sozinho quando ocioso e, se a cota mensal acabar, pausa até o
# mês seguinte em vez de cobrar. Um banco por ambiente, no mesmo servidor.
resource "azapi_resource" "database" {
  for_each = var.environments

  type = "Microsoft.Sql/servers/databases@2023-08-01"
  # Com sublinhado, não hífen: o db/init.sql da API faz "USE $(DatabaseName);" sem colchetes.
  name      = "${var.prefix}_${each.key}"
  parent_id = azurerm_mssql_server.main.id
  location  = azurerm_resource_group.data.location

  body = {
    sku = {
      name     = "GP_S_Gen5"
      tier     = "GeneralPurpose"
      family   = "Gen5"
      capacity = 2
    }
    properties = {
      useFreeLimit                     = true
      freeLimitExhaustionBehavior      = "AutoPause"
      autoPauseDelay                   = 60
      minCapacity                      = 0.5
      maxSizeBytes                     = 34359738368 # 32 GB, o teto da oferta gratuita
      requestedBackupStorageRedundancy = "Local"
      zoneRedundant                    = false
    }
  }
}

# A API (AKS) e a function (Flex Consumption) saem por IPs da Azure que mudam. A regra especial
# 0.0.0.0 libera só tráfego vindo de dentro da Azure. Ver o README para a alternativa descartada.
resource "azurerm_mssql_firewall_rule" "azure_services" {
  name             = "AllowAllWindowsAzureIps"
  server_id        = azurerm_mssql_server.main.id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"
}

resource "azurerm_mssql_firewall_rule" "admin" {
  count = var.admin_ip == "" ? 0 : 1

  name             = "allow-admin"
  server_id        = azurerm_mssql_server.main.id
  start_ip_address = var.admin_ip
  end_ip_address   = var.admin_ip
}
