###############################################################################
# Variables — BIDW MCP Servers
# ─────────────────────────────────────────────────────────────────────────────
# Image tags are the only values the CI pipeline bumps.
# Everything else is set once in terraform.tfvars and rarely changes.
###############################################################################

# ── Subscription & Location ──────────────────────────────────────────────────

variable "subscription_id" {
  description = "Azure Subscription GUID for alcgl-dev-bidw"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "eastus"
}

# ── Naming ───────────────────────────────────────────────────────────────────

variable "prefix" {
  description = "Resource name prefix (e.g. dev-bidw)"
  type        = string
}

variable "resource_group_name" {
  description = "Resource group for MCP infrastructure"
  type        = string
}

# ── Existing ACR ─────────────────────────────────────────────────────────────

variable "acr_name" {
  description = "Name of the Container Registry holding MCP images"
  type        = string
}

variable "acr_resource_group_name" {
  description = "Resource group of the ACR"
  type        = string
}

# ── Existing ADF ─────────────────────────────────────────────────────────────

variable "adf_resource_group_name" {
  description = "Resource group containing the target Data Factory"
  type        = string
}

variable "adf_name" {
  description = "Name of the target Azure Data Factory instance"
  type        = string
}

# ── Image Tags (CI-bumped) ───────────────────────────────────────────────────
#    These are the ONLY lines the build-and-release pipeline's sed touches.

variable "adf_mcp_image_tag" {
  description = "Container image tag for datafactory-mcp (git SHA tag from CI)"
  type        = string
}

variable "pbi_mcp_image_tag" {
  description = "Container image tag for powerbi-modeling-mcp (git SHA tag from CI)"
  type        = string
}

# ── Tags ─────────────────────────────────────────────────────────────────────

variable "common_tags" {
  description = "Tags applied to all resources"
  type        = map(string)
  default     = {}
}
