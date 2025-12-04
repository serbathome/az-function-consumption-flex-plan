
resource "random_string" "random" {
    length = 4
    special = false
    upper = false
}

resource "azurerm_resource_group" "rg" {
    name     = "rg-functionapp-flex-${random_string.random.result}"
    location = var.location
}

resource "azurerm_service_plan" "plan" {
    name                = "plan-functionapp-flex-${random_string.random.result}"
    location            = azurerm_resource_group.rg.location
    resource_group_name = azurerm_resource_group.rg.name
    sku_name            = "FC1"
    os_type = "Linux"
}

resource "azurerm_user_assigned_identity" "identity" {
  resource_group_name = azurerm_resource_group.rg.name
  location = azurerm_resource_group.rg.location
  name = "app-managed-identity-${random_string.random.result}"
}

resource "azurerm_storage_account" "storage" {
    name                     = "stfunctionappflex${random_string.random.result}"
    resource_group_name      = azurerm_resource_group.rg.name
    location                 = azurerm_resource_group.rg.location
    account_tier             = "Standard"
    account_replication_type = "LRS"
    shared_access_key_enabled = false
}

resource "azurerm_storage_container" "container" {
    name                  = "functionapp-container"
    container_access_type = "private"
    storage_account_id = azurerm_storage_account.storage.id 
}

resource "azurerm_role_assignment" "role" {
  scope                = azurerm_storage_account.storage.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azurerm_user_assigned_identity.identity.principal_id
}

resource "azurerm_function_app_flex_consumption" "flex_function_app" {
  name                = "funcapp-flex-${random_string.random.result}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  service_plan_id     = azurerm_service_plan.plan.id

  storage_container_type      = "blobContainer"
  storage_container_endpoint  = "${azurerm_storage_account.storage.primary_blob_endpoint}${azurerm_storage_container.container.name}"
  
  storage_authentication_type = "UserAssignedIdentity"
  storage_user_assigned_identity_id = azurerm_user_assigned_identity.identity.id

  runtime_name    = "python"
  runtime_version = "3.12"

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.identity.id]
  }

  app_settings = {
    "APPLICATIONINSIGHTS_AUTHENTICATION_STRING" = "ClientId=${azurerm_user_assigned_identity.identity.client_id};Authorization=AAD"
    "AzureWebJobsStorage" = ""
    "AzureWebJobsStorage__credential" = "managedidentity"
    "AzureWebJobsStorage__clientId" = azurerm_user_assigned_identity.identity.client_id
    "AzureWebJobsStorage__blobServiceUri" = azurerm_storage_account.storage.primary_blob_endpoint
  }
  site_config {
    minimum_tls_version                    = "1.2"
  }
}