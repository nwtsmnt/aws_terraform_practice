# Variable definitions for IAM User Groups module
# This module creates IAM groups for different teams within the organisation

variable "environment" {
  type        = string
  description = "The deployment environment (e.g., dev, staging, prod)"
}

variable "teams" {
  type = map(object({
    # Name of the team (used for group naming)
    name = string
    # Optional path for IAM group organisation (defaults to /groups/)
    path = optional(string, "/groups/")
    # Optional description for the group
    description = optional(string, "")
  }))
  description = "Map of team configurations to create IAM groups for"
  default     = {}
}

variable "enable_mfa_enforcement" {
  type        = bool
  description = "Whether to enforce MFA (Multi-Factor Authentication) for group members"
  default     = false
}

variable "tags" {
  type        = map(string)
  description = "Common tags to apply to all IAM groups"
  default     = {}
}

