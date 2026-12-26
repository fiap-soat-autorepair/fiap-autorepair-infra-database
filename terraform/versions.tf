terraform {
  required_version = ">= 1.9"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
    # Só para os bancos: o azurerm não expõe a oferta gratuita do Azure SQL (useFreeLimit).
    azapi = {
      source  = "Azure/azapi"
      version = "~> 2.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }

  # Storage account e resource group vêm do pipeline (-backend-config), a partir das variáveis
  # da organização criadas pelo bootstrap (repo fiap-autorepair-infra-k8s, pasta bootstrap/).
  backend "azurerm" {
    container_name   = "tfstate"
    key              = "infra-database.tfstate"
    use_oidc         = true
    use_azuread_auth = true
  }
}

provider "azurerm" {
  features {}

  # Os providers da assinatura são registrados uma vez pelo bootstrap. Sem isto, o azurerm tentaria
  # registrar dezenas de outros na primeira execução.
  resource_provider_registrations = "none"
}

provider "azapi" {}
