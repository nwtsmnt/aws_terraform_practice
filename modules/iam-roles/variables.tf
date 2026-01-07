# Variable definitions for IAM Roles module
# This module creates IAM roles for EC2 instances with least privilege permissions
# Following AWS best practices: separate role and policy definitions, use managed policies when possible

variable "environment" {
  type        = string
  description = "The deployment environment (e.g., dev, staging, prod)"
}

variable "roles" {
  type = map(object({
    # Name of the role (will be prefixed with environment)
    name = string
    # Description of the role's purpose
    description = string
    # Service principal that can assume this role (e.g., "ec2.amazonaws.com")
    service_principal = string
    # List of AWS managed policy ARNs to attach
    managed_policy_arns = optional(list(string), [])
    # Custom inline policies (for team-specific permissions)
    inline_policies = optional(map(object({
      # Policy document in JSON format
      policy = string
      # Policy name
      name = string
    })), {})
    # Path for organising roles in IAM console
    path = optional(string, "/")
  }))
  description = "Map of IAM role configurations for each team"
  default     = {}
}

variable "tags" {
  type        = map(string)
  description = "Common tags to apply to all IAM roles"
  default     = {}
}

