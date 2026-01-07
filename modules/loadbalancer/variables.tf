# Variable definitions for Load Balancer Module
# This module creates Application Load Balancers with target groups and listeners
# Following AWS best practices: proper health checks, SSL/TLS configuration, and security groups

variable "environment" {
  type        = string
  description = "The deployment environment (e.g., dev, staging, prod)"
}

variable "vpc_id" {
  type        = string
  description = "The ID of the VPC where the load balancer will be deployed"
}

variable "load_balancers" {
  type = map(object({
    # Load balancer name (will be prefixed with environment)
    name = string
    # Description of the load balancer's purpose
    description = string
    # Internal or internet-facing
    internal = optional(bool, false)
    # Subnet IDs for the load balancer (public subnets for internet-facing)
    subnet_ids = list(string)
    # Security group ID for the load balancer
    security_group_id = string
    # Enable deletion protection
    enable_deletion_protection = optional(bool, false)
    # Enable access logs
    enable_access_logs = optional(bool, false)
    # S3 bucket for access logs (required if enable_access_logs is true)
    access_logs_bucket = optional(string, null)
    # Target group configuration
    target_groups = map(object({
      # Target group name
      name = string
      # Port for target group
      port = number
      # Protocol (HTTP or HTTPS)
      protocol = optional(string, "HTTP")
      # Health check configuration
      health_check = optional(object({
        enabled             = optional(bool, true)
        healthy_threshold   = optional(number, 2)
        unhealthy_threshold = optional(number, 2)
        timeout             = optional(number, 5)
        interval            = optional(number, 30)
        path                = optional(string, "/")
        protocol            = optional(string, "HTTP")
        matcher             = optional(string, "200")
      }), {
        enabled             = true
        healthy_threshold   = 2
        unhealthy_threshold = 2
        timeout             = 5
        interval            = 30
        path                = "/"
        protocol            = "HTTP"
        matcher             = "200"
      })
      # Target type: instance or ip
      target_type = optional(string, "instance")
      # Deregistration delay in seconds
      deregistration_delay = optional(number, 300)
      # Stickiness configuration
      stickiness = optional(object({
        enabled = optional(bool, false)
        type    = optional(string, "lb_cookie")
        cookie_duration = optional(number, 86400)
      }), {
        enabled        = false
        type           = "lb_cookie"
        cookie_duration = 86400
      })
    }))
    # Listener configuration
    listeners = map(object({
      # Listener name
      name = string
      # Port for listener
      port = number
      # Protocol (HTTP or HTTPS)
      protocol = string
      # SSL certificate ARN (required for HTTPS)
      certificate_arn = optional(string, null)
      # SSL policy (for HTTPS listeners)
      ssl_policy = optional(string, "ELBSecurityPolicy-TLS13-1-2-2021-06")
      # Default action type: forward, redirect, or fixed-response
      default_action_type = optional(string, "forward")
      # Target group key for forwarding (required if default_action_type is forward)
      target_group_key = optional(string, null)
      # Redirect configuration (required if default_action_type is redirect)
      redirect = optional(object({
        port        = optional(string, "443")
        protocol    = optional(string, "HTTPS")
        status_code = optional(string, "HTTP_301")
      }), null)
    }))
  }))
  description = "Map of Application Load Balancer configurations"
  default     = {}
}

variable "tags" {
  type        = map(string)
  description = "Common tags to apply to all load balancer resources"
  default     = {}
}

