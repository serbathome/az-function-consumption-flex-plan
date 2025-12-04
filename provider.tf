terraform {
  required_providers {
    azurerm = {
      source = "hashicorp/azurerm"
      version = "4.54.0"
    }
  }
}

provider "azurerm" {
  # Configuration options
    features {}
    subscription_id = var.subscription_id
    storage_use_azuread = true
}

provider "random" {
    # Configuration options
}