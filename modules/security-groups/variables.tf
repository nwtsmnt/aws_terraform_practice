# Variable definitions for Security Groups module
# This module creates security groups for different teams with strict inbound and outbound rules
# Following AWS best practices: least privilege, descriptive naming, and proper documentation

variable "vpc_id" {
  type        = string
  description = "The ID of the VPC where security groups will be created"
}

variable "environment" {
  type        = string
  description = "The deployment environment (e.g., dev, staging, prod)"
}

variable "vpc_cidr" {
  type        = string
  description = "CIDR block of the VPC for allowing internal traffic"
}

variable "security_groups" {
  type = map(object({
    # Name of the security group (will be prefixed with environment)
    name        = string
    # Description of the security group's purpose
    description = string
    # Inbound rules (ingress)
    ingress = list(object({
      description      = string
      from_port        = number
      to_port          = number
      protocol         = string
      cidr_blocks      = optional(list(string), [])
      ipv6_cidr_blocks = optional(list(string), [])
      # Reference to other security groups (for inter-SG communication)
      security_groups = optional(list(string), [])
      # Allow traffic from self (same security group)
      self = optional(bool, false)
    }))
    # Outbound rules (egress)
    egress = list(object({
      description      = string
      from_port        = number
      to_port          = number
      protocol         = string
      cidr_blocks      = optional(list(string), [])
      ipv6_cidr_blocks = optional(list(string), [])
      # Reference to other security groups
      security_groups = optional(list(string), [])
      # Allow traffic to self
      self = optional(bool, false)
    }))
  }))
  description = "Map of security group configurations for each team"
  default     = {}
}

variable "tags" {
  type        = map(string)
  description = "Common tags to apply to all security groups"
  default     = {}
}

