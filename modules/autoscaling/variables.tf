# Variable definitions for Auto-Scaling Module
# This module creates Launch Templates, Auto Scaling Groups, and scaling policies
# Following AWS best practices: Launch Templates over Launch Configurations, proper scaling policies, and health checks

variable "environment" {
  type        = string
  description = "The deployment environment (e.g., dev, staging, prod)"
}

variable "autoscaling_groups" {
  type = map(object({
    # Auto Scaling Group name (will be prefixed with environment)
    name = string
    # Description of the ASG's purpose
    description = string
    # Launch Template configuration
    launch_template = object({
      # AMI ID for instances
      ami_id = string
      # Instance type (e.g., t3.medium)
      instance_type = string
      # Security group ID to associate with instances
      security_group_id = string
      # IAM instance profile name
      iam_instance_profile = string
      # Associate public IP (true for public subnets, false for private)
      associate_public_ip = optional(bool, false)
      # User data script for instance bootstrap
      user_data = optional(string, null)
      # Key pair name for SSH access (optional)
      key_name = optional(string, null)
      # Root block device configuration
      root_block_device = optional(object({
        volume_type = optional(string, "gp3")
        volume_size = optional(number, 20)
        encrypted   = optional(bool, true)
      }), {
        volume_type = "gp3"
        volume_size = 20
        encrypted   = true
      })
    })
    # Auto Scaling Group configuration
    asg_config = object({
      # Minimum number of instances
      min_size = number
      # Maximum number of instances
      max_size = number
      # Desired number of instances
      desired_capacity = number
      # List of subnet IDs where instances will be launched
      subnet_ids = list(string)
      # Health check type: "EC2" or "ELB"
      health_check_type = optional(string, "EC2")
      # Health check grace period in seconds
      health_check_grace_period = optional(number, 300)
      # Target group ARNs for load balancer integration (optional)
      target_group_arns = optional(list(string), [])
      # Wait for capacity timeout
      wait_for_capacity_timeout = optional(string, "10m")
    })
    # Scaling policy configuration
    scaling_policies = optional(object({
      # Scale-out policy (when to add instances)
      scale_out = optional(object({
        # Scaling adjustment (number of instances to add)
        adjustment = optional(number, 1)
        # Cooldown period in seconds
        cooldown = optional(number, 300)
        # CloudWatch alarm threshold (CPU percentage)
        cpu_threshold = optional(number, 70)
        # Evaluation periods for alarm
        evaluation_periods = optional(number, 2)
        # Period in seconds for metric evaluation
        period = optional(number, 120)
      }), {
        adjustment        = 1
        cooldown          = 300
        cpu_threshold     = 70
        evaluation_periods = 2
        period            = 120
      })
      # Scale-in policy (when to remove instances)
      scale_in = optional(object({
        # Scaling adjustment (number of instances to remove, negative value)
        adjustment = optional(number, -1)
        # Cooldown period in seconds
        cooldown = optional(number, 300)
        # CloudWatch alarm threshold (CPU percentage)
        cpu_threshold = optional(number, 30)
        # Evaluation periods for alarm
        evaluation_periods = optional(number, 2)
        # Period in seconds for metric evaluation
        period = optional(number, 120)
      }), {
        adjustment        = -1
        cooldown          = 300
        cpu_threshold     = 30
        evaluation_periods = 2
        period            = 120
      })
    }), {
      scale_out = {
        adjustment        = 1
        cooldown          = 300
        cpu_threshold     = 70
        evaluation_periods = 2
        period            = 120
      }
      scale_in = {
        adjustment        = -1
        cooldown          = 300
        cpu_threshold     = 30
        evaluation_periods = 2
        period            = 120
      }
    })
  }))
  description = "Map of Auto Scaling Group configurations"
  default     = {}
}

variable "tags" {
  type        = map(string)
  description = "Common tags to apply to all Auto Scaling resources"
  default     = {}
}

