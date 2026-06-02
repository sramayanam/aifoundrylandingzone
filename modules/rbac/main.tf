# =============================================================================
# RBAC Module - Microsoft Foundry Role-Based Access Control
# =============================================================================
# Uses Foundry-specific RBAC roles per official documentation:
# https://learn.microsoft.com/azure/foundry/concepts/rbac-foundry
#
# NOTE: Foundry roles were recently renamed. Using role definition GUIDs
# (not names) as recommended during the rename rollout period.
# =============================================================================

# Data source for current configuration
data "azurerm_client_config" "current" {}

locals {
  # Microsoft Foundry built-in role definition GUIDs
  # Use GUIDs to avoid issues during the role rename rollout
  foundry_user_role_id            = "/providers/Microsoft.Authorization/roleDefinitions/53ca6127-db72-4b80-b1b0-d745d6d5456d"
  foundry_owner_role_id           = "/providers/Microsoft.Authorization/roleDefinitions/c883944f-8b7b-4483-af10-35834be79c4a"
  foundry_account_owner_role_id   = "/providers/Microsoft.Authorization/roleDefinitions/e47c6f54-e4a2-4754-9501-8e0985b135e1"
  foundry_project_manager_role_id = "/providers/Microsoft.Authorization/roleDefinitions/eadc314b-1a2d-4efa-be10-5d325db5065e"
}

# =============================================================================
# Foundry Account Roles for Core Services (Account-level managed identity)
# =============================================================================

# Storage Blob Data Contributor role for Foundry account
resource "azurerm_role_assignment" "storage_blob_data_contributor_ai_foundry_account" {
  name                 = uuidv5("dns", "${var.ai_foundry_account_name}${var.ai_foundry_account_principal_id}${var.storage_account_name}storageblobdatacontributor")
  scope                = var.storage_account_id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = var.ai_foundry_account_principal_id
}

# Search Service Contributor role for Foundry account
resource "azurerm_role_assignment" "search_service_contributor_ai_foundry_account" {
  name                 = uuidv5("dns", "${var.ai_foundry_account_name}${var.ai_foundry_account_principal_id}${var.search_service_name}searchservicecontributor")
  scope                = var.search_service_id
  role_definition_name = "Search Service Contributor"
  principal_id         = var.ai_foundry_account_principal_id
}

# =============================================================================
# Foundry Project Roles for Core Services
# =============================================================================

# Foundry User role for project managed identity on account (minimum requirement)
# Per docs: "Assign the Foundry User role on your Foundry resource to your project's managed identity"
resource "azurerm_role_assignment" "foundry_user_project_on_account" {
  name               = uuidv5("dns", "${var.ai_foundry_project_name}${var.ai_foundry_project_principal_id}${var.ai_foundry_account_name}foundryuser")
  scope              = var.ai_foundry_account_id
  role_definition_id = local.foundry_user_role_id
  principal_id       = var.ai_foundry_project_principal_id
}

# Storage Blob Data Contributor role for Foundry project
resource "azurerm_role_assignment" "storage_blob_data_contributor_ai_foundry_project" {
  name                 = uuidv5("dns", "${var.ai_foundry_project_name}${var.ai_foundry_project_principal_id}${var.storage_account_name}storageblobdatacontributor")
  scope                = var.storage_account_id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = var.ai_foundry_project_principal_id
}

# Search Index Data Contributor role for Foundry project
resource "azurerm_role_assignment" "search_index_data_contributor_ai_foundry_project" {
  name                 = uuidv5("dns", "${var.ai_foundry_project_name}${var.ai_foundry_project_principal_id}${var.search_service_name}searchindexdatacontributor")
  scope                = var.search_service_id
  role_definition_name = "Search Index Data Contributor"
  principal_id         = var.ai_foundry_project_principal_id
}

# Search Service Contributor role for Foundry project
resource "azurerm_role_assignment" "search_service_contributor_ai_foundry_project" {
  name                 = uuidv5("dns", "${var.ai_foundry_project_name}${var.ai_foundry_project_principal_id}${var.search_service_name}searchservicecontributor")
  scope                = var.search_service_id
  role_definition_name = "Search Service Contributor"
  principal_id         = var.ai_foundry_project_principal_id
}

# Storage Blob Data Owner role for Foundry project
resource "azurerm_role_assignment" "storage_blob_data_owner_ai_foundry_project" {
  name                 = uuidv5("dns", "${var.ai_foundry_project_name}${var.ai_foundry_project_principal_id}${var.storage_account_name}storageblobdataowner")
  scope                = var.storage_account_id
  role_definition_name = "Storage Blob Data Owner"
  principal_id         = var.ai_foundry_project_principal_id
}

# =============================================================================
# Key Vault Roles (if Key Vault is created)
# =============================================================================

# Key Vault Administrator role for current user/service principal
resource "azurerm_role_assignment" "key_vault_admin" {
  count = var.create_key_vault ? 1 : 0

  scope                = var.key_vault_id
  role_definition_name = "Key Vault Administrator"
  principal_id         = data.azurerm_client_config.current.object_id
}

# Key Vault Crypto User role for AI Foundry project managed identity
resource "azurerm_role_assignment" "ai_foundry_key_vault_user" {
  count = var.create_key_vault && var.enable_customer_managed_keys ? 1 : 0

  scope                = var.key_vault_id
  role_definition_name = "Key Vault Crypto User"
  principal_id         = var.ai_foundry_project_principal_id
}

# Additional Key Vault Administrator roles
resource "azurerm_role_assignment" "additional_key_vault_admins" {
  for_each = var.create_key_vault ? toset(var.additional_key_vault_administrators) : []

  scope                = var.key_vault_id
  role_definition_name = "Key Vault Administrator"
  principal_id         = each.value
}

# Additional Key Vault Crypto User roles
resource "azurerm_role_assignment" "additional_key_vault_users" {
  for_each = var.create_key_vault ? toset(var.additional_key_vault_users) : []

  scope                = var.key_vault_id
  role_definition_name = "Key Vault Crypto User"
  principal_id         = each.value
}

# =============================================================================
# Optional: Reader roles for monitoring and troubleshooting
# =============================================================================

# Reader role for Foundry project on the resource group (optional)
resource "azurerm_role_assignment" "ai_foundry_resource_group_reader" {
  count = var.environment == "dev" ? 1 : 0 # Only in dev environment for troubleshooting

  name                 = uuidv5("dns", "${var.ai_foundry_project_name}${var.ai_foundry_project_principal_id}${var.resource_group_name}reader")
  scope                = "/subscriptions/${data.azurerm_client_config.current.subscription_id}/resourceGroups/${var.resource_group_name}"
  role_definition_name = "Reader"
  principal_id         = var.ai_foundry_project_principal_id
}

# =============================================================================
# Platform Admin Users - Foundry Owner Role + Data Plane Access
# Per docs: "Don't assign built-in roles that start with Cognitive Services"
# Platform admins get Foundry Owner for full Foundry access
# =============================================================================

# Foundry Owner role for platform admin users (Foundry account scope)
# Grants: Create projects/accounts, build & develop, role assignments, manage models, publish agents
resource "azurerm_role_assignment" "platform_admin_users_foundry_owner_account" {
  for_each = toset(var.platform_admin_user_object_ids)

  scope              = var.ai_foundry_account_id
  role_definition_id = local.foundry_owner_role_id
  principal_id       = each.value
}

# Storage Blob Data Contributor role for platform admin users
resource "azurerm_role_assignment" "platform_admin_users_storage_blob_data_contributor" {
  for_each = toset(var.platform_admin_user_object_ids)

  scope                = var.storage_account_id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = each.value
}

# Storage Blob Data Owner role for platform admin users
resource "azurerm_role_assignment" "platform_admin_users_storage_blob_data_owner" {
  for_each = toset(var.platform_admin_user_object_ids)

  scope                = var.storage_account_id
  role_definition_name = "Storage Blob Data Owner"
  principal_id         = each.value
}

# Search Index Data Contributor role for platform admin users
resource "azurerm_role_assignment" "platform_admin_users_search_index_data_contributor" {
  for_each = toset(var.platform_admin_user_object_ids)

  scope                = var.search_service_id
  role_definition_name = "Search Index Data Contributor"
  principal_id         = each.value
}

# Search Service Contributor role for platform admin users
resource "azurerm_role_assignment" "platform_admin_users_search_service_contributor" {
  for_each = toset(var.platform_admin_user_object_ids)

  scope                = var.search_service_id
  role_definition_name = "Search Service Contributor"
  principal_id         = each.value
}

# Key Vault access for platform admin users (if Key Vault created)
resource "azurerm_role_assignment" "platform_admin_users_key_vault_admin" {
  for_each = var.create_key_vault ? toset(var.platform_admin_user_object_ids) : []

  scope                = var.key_vault_id
  role_definition_name = "Key Vault Administrator"
  principal_id         = each.value
}

# Resource group Reader access for platform admin users (all environments)
resource "azurerm_role_assignment" "platform_admin_users_resource_group_reader" {
  for_each = var.create_resource_group_reader_assignments ? toset(var.platform_admin_user_object_ids) : []

  scope                = "/subscriptions/${data.azurerm_client_config.current.subscription_id}/resourceGroups/${var.resource_group_name}"
  role_definition_name = "Reader"
  principal_id         = each.value

  lifecycle {
    create_before_destroy = false
  }

  depends_on = [
    azurerm_role_assignment.platform_admin_users_storage_blob_data_contributor
  ]
}

# =============================================================================
# Platform Admin Groups - Foundry Owner Role + Data Plane Access
# Per docs: Use Microsoft Entra groups to simplify role assignments
# =============================================================================

# Foundry Owner role for platform admin groups (Foundry account scope)
resource "azurerm_role_assignment" "platform_admin_groups_foundry_owner_account" {
  for_each = toset(var.platform_admin_group_object_ids)

  scope              = var.ai_foundry_account_id
  role_definition_id = local.foundry_owner_role_id
  principal_id       = each.value
}

# Storage Blob Data Contributor role for platform admin groups
resource "azurerm_role_assignment" "platform_admin_groups_storage_blob_data_contributor" {
  for_each = toset(var.platform_admin_group_object_ids)

  scope                = var.storage_account_id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = each.value
}

# Storage Blob Data Owner role for platform admin groups
resource "azurerm_role_assignment" "platform_admin_groups_storage_blob_data_owner" {
  for_each = toset(var.platform_admin_group_object_ids)

  scope                = var.storage_account_id
  role_definition_name = "Storage Blob Data Owner"
  principal_id         = each.value
}

# Search Index Data Contributor role for platform admin groups
resource "azurerm_role_assignment" "platform_admin_groups_search_index_data_contributor" {
  for_each = toset(var.platform_admin_group_object_ids)

  scope                = var.search_service_id
  role_definition_name = "Search Index Data Contributor"
  principal_id         = each.value
}

# Search Service Contributor role for platform admin groups
resource "azurerm_role_assignment" "platform_admin_groups_search_service_contributor" {
  for_each = toset(var.platform_admin_group_object_ids)

  scope                = var.search_service_id
  role_definition_name = "Search Service Contributor"
  principal_id         = each.value
}

# Key Vault access for platform admin groups (if Key Vault created)
resource "azurerm_role_assignment" "platform_admin_groups_key_vault_admin" {
  for_each = var.create_key_vault ? toset(var.platform_admin_group_object_ids) : []

  scope                = var.key_vault_id
  role_definition_name = "Key Vault Administrator"
  principal_id         = each.value
}

# Resource group Reader access for platform admin groups (all environments)
resource "azurerm_role_assignment" "platform_admin_groups_resource_group_reader" {
  for_each = var.create_resource_group_reader_assignments ? toset(var.platform_admin_group_object_ids) : []

  scope                = "/subscriptions/${data.azurerm_client_config.current.subscription_id}/resourceGroups/${var.resource_group_name}"
  role_definition_name = "Reader"
  principal_id         = each.value

  lifecycle {
    create_before_destroy = false
  }

  depends_on = [
    azurerm_role_assignment.platform_admin_groups_storage_blob_data_contributor
  ]
}
