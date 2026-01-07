# Variable definitions for Compute Module
# This module creates EC2 instances for different teams with proper configuration
# Following AWS best practices: IAM roles, security groups, subnet placement, and metadata service configuration

variable "environment" {
  type        = string
  description = "The deployment environment (e.g., dev, staging, prod)"
}

variable "instances" {
  type = map(object({
    # Instance name (will be prefixed with environment)
    name = string
    # Description of the instance's purpose
    description = string
    # AMI ID for the instance (use data source or variable)
    ami_id = string
    # Instance type (e.g., t3.medium, t3.small)
    instance_type = string
    # Subnet ID where instance will be deployed
    subnet_id = string
    # Security group ID to associate with instance
    security_group_id = string
    # IAM instance profile name for the instance
    iam_instance_profile = string
    # Associate public IP (true for public subnets, false for private)
    associate_public_ip = optional(bool, false)
    # Enable detailed monitoring
    monitoring = optional(bool, false)
    # User data script for instance bootstrap
    user_data = optional(string, null)
    # Key pair name for SSH access (optional)
    key_name = optional(string, null)
    # Enable IMDSv2 (Instance Metadata Service Version 2) for enhanced security
    metadata_options = optional(object({
      http_endpoint               = optional(string, "enabled")
      http_tokens                 = optional(string, "required") # IMDSv2 required
      http_put_response_hop_limit = optional(number, 1)
      instance_metadata_tags      = optional(string, "disabled")
    }), {
      http_endpoint               = "enabled"
      http_tokens                 = "required"
      http_put_response_hop_limit = 1
      instance_metadata_tags      = "disabled"
    })
    # Root block device configuration
    root_block_device = optional(object({
      volume_type = optional(string, "gp3")
      volume_size = optional(number, 20)
      encrypted   = optional(bool, true)
      delete_on_termination = optional(bool, true)
    }), {
      volume_type           = "gp3"
      volume_size           = 20
      encrypted             = true
      delete_on_termination = true
    })
  }))
  description = "Map of EC2 instance configurations for each team"
  default     = {}
}

variable "tags" {
  type        = map(string)
  description = "Common tags to apply to all EC2 instances"
  default     = {}
}

