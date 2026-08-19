###############################################################################
# BIDW MCP Servers — Azure Data Factory + Power BI
# Catalog workload: azure-mcp-bidw
# ─────────────────────────────────────────────────────────────────────────────
# Deploys two MCP server Container Apps for Claude Connect:
#   1. Microsoft.DataFactory.MCP  → targets dev-ingrs-eus1-adf
#   2. powerbi-modeling-mcp       → Power BI semantic model access
#
# Follows the build-once-promote pattern:
#   - Images are built in the azure-mcp-server repo CI
#   - Tag bumps in this tfvars trigger TFC apply
###############################################################################

terraform {
  required_version = ">= 1.5"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 3.0"
    }
  }
}

provider "azurerm" {
  subscription_id = var.subscription_id
  features {}
}

# ── Data Sources ─────────────────────────────────────────────────────────────

data "azurerm_resource_group" "adf" {
  name = var.adf_resource_group_name
}

data "azurerm_data_factory" "bidw" {
  name                = var.adf_name
  resource_group_name = var.adf_resource_group_name
}

data "azurerm_container_registry" "acr" {
  name                = var.acr_name
  resource_group_name = var.acr_resource_group_name
}

# ── Resource Group ───────────────────────────────────────────────────────────

resource "azurerm_resource_group" "mcp" {
  name     = var.resource_group_name
  location = var.location
  tags     = var.common_tags
}

# ── User-Assigned Managed Identity ───────────────────────────────────────────

resource "azurerm_user_assigned_identity" "mcp" {
  name                = "${var.prefix}-mcp-identity"
  resource_group_name = azurerm_resource_group.mcp.name
  location            = azurerm_resource_group.mcp.location
  tags                = var.common_tags
}

# ADF Data Factory Contributor — lets the MCP server read/trigger ADF pipelines
resource "azurerm_role_assignment" "mcp_adf_contributor" {
  scope                = data.azurerm_data_factory.bidw.id
  role_definition_name = "Data Factory Contributor"
  principal_id         = azurerm_user_assigned_identity.mcp.principal_id
}

# ACR Pull — lets Container Apps pull images
resource "azurerm_role_assignment" "mcp_acr_pull" {
  scope                = data.azurerm_container_registry.acr.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_user_assigned_identity.mcp.principal_id
}

# ── Log Analytics ────────────────────────────────────────────────────────────

resource "azurerm_log_analytics_workspace" "mcp" {
  name                = "${var.prefix}-mcp-law"
  resource_group_name = azurerm_resource_group.mcp.name
  location            = azurerm_resource_group.mcp.location
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = var.common_tags
}

# ── Container App Environment ────────────────────────────────────────────────

resource "azurerm_container_app_environment" "mcp" {
  name                       = "${var.prefix}-mcp-env"
  resource_group_name        = azurerm_resource_group.mcp.name
  location                   = azurerm_resource_group.mcp.location
  log_analytics_workspace_id = azurerm_log_analytics_workspace.mcp.id
  tags                       = var.common_tags
}

# ── Container App: ADF MCP Server ────────────────────────────────────────────

resource "azurerm_container_app" "adf_mcp" {
  name                         = "${var.prefix}-mcp-adf"
  container_app_environment_id = azurerm_container_app_environment.mcp.id
  resource_group_name          = azurerm_resource_group.mcp.name
  revision_mode                = "Single"
  tags                         = var.common_tags

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.mcp.id]
  }

  registry {
    server   = data.azurerm_container_registry.acr.login_server
    identity = azurerm_user_assigned_identity.mcp.id
  }

  template {
    min_replicas = 1
    max_replicas = 3

    container {
      name   = "datafactory-mcp"
      image  = "${data.azurerm_container_registry.acr.login_server}/datafactory-mcp:${var.adf_mcp_image_tag}"
      cpu    = 0.5
      memory = "1Gi"

      env {
        name  = "AZURE_DATA_FACTORY_NAME"
        value = var.adf_name
      }
      env {
        name  = "AZURE_DATA_FACTORY_RESOURCE_GROUP"
        value = var.adf_resource_group_name
      }
      env {
        name  = "AZURE_SUBSCRIPTION_ID"
        value = var.subscription_id
      }
      env {
        name  = "AZURE_CLIENT_ID"
        value = azurerm_user_assigned_identity.mcp.client_id
      }
    }
  }

  ingress {
    external_enabled = true
    target_port      = 8080
    transport        = "http"

    traffic_weight {
      percentage      = 100
      latest_revision = true
    }
  }
}

# ── Container App: Power BI MCP Server ───────────────────────────────────────

resource "azurerm_container_app" "pbi_mcp" {
  name                         = "${var.prefix}-mcp-pbi"
  container_app_environment_id = azurerm_container_app_environment.mcp.id
  resource_group_name          = azurerm_resource_group.mcp.name
  revision_mode                = "Single"
  tags                         = var.common_tags

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.mcp.id]
  }

  registry {
    server   = data.azurerm_container_registry.acr.login_server
    identity = azurerm_user_assigned_identity.mcp.id
  }

  template {
    min_replicas = 1
    max_replicas = 3

    container {
      name   = "powerbi-modeling-mcp"
      image  = "${data.azurerm_container_registry.acr.login_server}/powerbi-modeling-mcp:${var.pbi_mcp_image_tag}"
      cpu    = 0.5
      memory = "1Gi"

      env {
        name  = "AZURE_CLIENT_ID"
        value = azurerm_user_assigned_identity.mcp.client_id
      }
    }
  }

  ingress {
    external_enabled = true
    target_port      = 8080
    transport        = "http"

    traffic_weight {
      percentage      = 100
      latest_revision = true
    }
  }
}
