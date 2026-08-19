###############################################################################
# terraform.tfvars — BIDW MCP Servers (DEV)
#
# Catalog path: tenants/prd-alcgl/ciops/azure-mcp-bidw-dev/terraform.tfvars
#
# ⚠ IMAGE TAGS BELOW are bumped automatically by the CI pipeline.
#   Do not edit them manually — the build-and-release workflow uses sed
#   to update the tag after each build.
###############################################################################

# ── Subscription ─────────────────────────────────────────────────────────────
subscription_id = "REPLACE_WITH_ALCGL_DEV_BIDW_SUBSCRIPTION_GUID"

# ── Location ─────────────────────────────────────────────────────────────────
location = "eastus"

# ── Naming ───────────────────────────────────────────────────────────────────
prefix              = "dev-bidw"
resource_group_name = "dev-bidw-mcp-rg"

# ── Existing ACR (from the azure-mcp-server pipeline) ────────────────────────
acr_name                = "REPLACE_WITH_DEV_ACR_NAME"
acr_resource_group_name = "REPLACE_WITH_DEV_ACR_RG"

# ── Target ADF (from Meghana's ticket) ───────────────────────────────────────
adf_resource_group_name = "dev-ingrs-rg"
adf_name                = "dev-ingrs-eus1-adf"

# ── Image Tags (CI-managed — do not edit manually) ───────────────────────────
adf_mcp_image_tag = "0.24.0-beta"
pbi_mcp_image_tag = "0.5.0-beta.12"

# ── Tags ─────────────────────────────────────────────────────────────────────
common_tags = {
  Project     = "MCP-Servers-Claude"
  Team        = "BIDW"
  Environment = "dev"
  ManagedBy   = "Terraform"
  RequestedBy = "Meghana Sharma"
}
