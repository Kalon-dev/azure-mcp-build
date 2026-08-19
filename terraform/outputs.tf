###############################################################################
# Outputs — BIDW MCP Servers
###############################################################################

output "adf_mcp_fqdn" {
  description = "FQDN of the ADF MCP server Container App"
  value       = azurerm_container_app.adf_mcp.ingress[0].fqdn
}

output "pbi_mcp_fqdn" {
  description = "FQDN of the Power BI MCP server Container App"
  value       = azurerm_container_app.pbi_mcp.ingress[0].fqdn
}

output "managed_identity_client_id" {
  description = "Client ID of the MCP managed identity (for RBAC grants)"
  value       = azurerm_user_assigned_identity.mcp.client_id
}

output "managed_identity_principal_id" {
  description = "Principal ID of the MCP managed identity"
  value       = azurerm_user_assigned_identity.mcp.principal_id
}

output "claude_mcp_config" {
  description = "JSON config snippet for Claude Connect MCP server setup"
  value = jsonencode({
    servers = {
      "DataFactory.MCP" = {
        type = "http"
        url  = "https://${azurerm_container_app.adf_mcp.ingress[0].fqdn}/mcp"
      }
      "powerbi-modeling-mcp" = {
        type = "http"
        url  = "https://${azurerm_container_app.pbi_mcp.ingress[0].fqdn}/mcp"
      }
    }
  })
  sensitive = false
}
