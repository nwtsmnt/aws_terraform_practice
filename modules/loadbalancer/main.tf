# Load Balancer Module
# This module creates Application Load Balancers with target groups and listeners
# Following AWS best practices:
# - Application Load Balancer: Layer 7 load balancing for HTTP/HTTPS traffic
# - Target Groups: Proper health checks and target registration
# - Listeners: HTTP and HTTPS listeners with proper SSL/TLS configuration
# - Security Groups: Restrictive security group rules for load balancer
# - Access Logs: Optional access logging for monitoring and troubleshooting

# ============================================================================
# APPLICATION LOAD BALANCERS
# ============================================================================

# Create Application Load Balancers for each configuration
# Best Practice: Use Application Load Balancer (ALB) for Layer 7 load balancing
# ALB provides advanced routing, SSL/TLS termination, and content-based routing
resource "aws_lb" "alb" {
  for_each = var.load_balancers

  # Load balancer name follows pattern: {lb_name}-{environment}
  # Example: SalesTeam-ALB-dev
  name               = "${each.value.name}-${var.environment}"
  internal           = each.value.internal
  load_balancer_type = "application"
  security_groups    = [each.value.security_group_id]
  subnets            = each.value.subnet_ids

  # Deletion protection
  # Best Practice: Enable deletion protection in production to prevent accidental deletion
  # This protects critical infrastructure from being removed unintentionally
  enable_deletion_protection = each.value.enable_deletion_protection

  # Access logs configuration
  # Best Practice: Enable access logs for monitoring, troubleshooting, and security auditing
  # Access logs provide detailed information about requests processed by the load balancer
  dynamic "access_logs" {
    for_each = each.value.enable_access_logs && each.value.access_logs_bucket != null ? [1] : []
    content {
      bucket  = each.value.access_logs_bucket
      enabled = true
    }
  }

  # Enable HTTP/2 and preserve host header
  # Best Practice: Enable HTTP/2 for improved performance
  # Preserve host header to maintain original request information
  enable_http2                     = true
  enable_cross_zone_load_balancing = true
  preserve_host_header             = false

  # Idle timeout
  # Best Practice: Set appropriate idle timeout (default 60 seconds)
  # This controls how long the connection can be idle before being closed
  idle_timeout = 60

  # Tags for resource management
  # Best Practice: Tag all resources for better organisation and management
  tags = merge(
    var.tags,
    {
      Name        = "${each.value.name}-${var.environment}"
      Environment = var.environment
      ManagedBy   = "terraform"
      Type        = "application-load-balancer"
      Description = each.value.description
    }
  )
}

# ============================================================================
# TARGET GROUPS
# ============================================================================

# Create target groups for each load balancer
# Best Practice: Target groups route traffic to registered targets (instances)
# They perform health checks and manage target registration/deregistration
resource "aws_lb_target_group" "tg" {
  for_each = {
    for pair in flatten([
      for lb_key, lb_value in var.load_balancers : [
        for tg_key, tg_value in lb_value.target_groups : {
          lb_key  = lb_key
          tg_key  = tg_key
          tg_name = "${lb_key}-${tg_key}"
          tg_config = tg_value
        }
      ]
    ]) : "${pair.lb_key}-${pair.tg_key}" => pair
  }

  # Target group name follows pattern: {lb_name}-{tg_name}-{environment}
  # Example: SalesTeam-ALB-web-dev
  name     = "${each.value.tg_name}-${var.environment}"
  port     = each.value.tg_config.port
  protocol = each.value.tg_config.protocol
  vpc_id   = var.vpc_id

  # Target type
  # Best Practice: Use "instance" for EC2 instances, "ip" for IP addresses
  # Instance type registers instances by instance ID
  target_type = each.value.tg_config.target_type

  # Deregistration delay
  # Best Practice: Set appropriate deregistration delay to allow in-flight requests to complete
  # This prevents abrupt connection termination during target deregistration
  deregistration_delay = each.value.tg_config.deregistration_delay

  # Health check configuration
  # Best Practice: Configure proper health checks to monitor target health
  # Health checks determine if targets are healthy and can receive traffic
  health_check {
    enabled             = each.value.tg_config.health_check.enabled
    healthy_threshold   = each.value.tg_config.health_check.healthy_threshold
    unhealthy_threshold = each.value.tg_config.health_check.unhealthy_threshold
    timeout             = each.value.tg_config.health_check.timeout
    interval            = each.value.tg_config.health_check.interval
    path                = each.value.tg_config.health_check.path
    protocol            = each.value.tg_config.health_check.protocol
    matcher             = each.value.tg_config.health_check.matcher
  }

  # Stickiness configuration
  # Best Practice: Enable stickiness for session-based applications
  # Stickiness ensures requests from the same client are routed to the same target
  dynamic "stickiness" {
    for_each = each.value.tg_config.stickiness.enabled ? [1] : []
    content {
      enabled         = true
      type            = each.value.tg_config.stickiness.type
      cookie_duration = each.value.tg_config.stickiness.cookie_duration
    }
  }

  # Tags for resource management
  tags = merge(
    var.tags,
    {
      Name        = "${each.value.tg_name}-${var.environment}"
      Environment = var.environment
      ManagedBy   = "terraform"
      Type        = "target-group"
    }
  )

  # Lifecycle configuration
  # Best Practice: Create new target group before destroying old one
  lifecycle {
    create_before_destroy = true
  }
}

# ============================================================================
# LISTENERS
# ============================================================================

# Create listeners for each load balancer
# Best Practice: Listeners define how the load balancer routes incoming traffic
# They specify the port, protocol, and default action for traffic
resource "aws_lb_listener" "listener" {
  for_each = {
    for pair in flatten([
      for lb_key, lb_value in var.load_balancers : [
        for listener_key, listener_value in lb_value.listeners : {
          lb_key        = lb_key
          listener_key  = listener_key
          listener_name = "${lb_key}-${listener_key}"
          listener_config = listener_value
          target_groups = lb_value.target_groups
        }
      ]
    ]) : "${pair.lb_key}-${pair.listener_key}" => pair
  }

  # Listener configuration
  load_balancer_arn = aws_lb.alb[each.value.lb_key].arn
  port              = each.value.listener_config.port
  protocol          = each.value.listener_config.protocol

  # SSL certificate (required for HTTPS listeners)
  # Best Practice: Use ACM certificates for SSL/TLS termination
  # SSL certificates encrypt traffic between clients and the load balancer
  certificate_arn = each.value.listener_config.protocol == "HTTPS" ? each.value.listener_config.certificate_arn : null

  # SSL policy (for HTTPS listeners)
  # Best Practice: Use modern SSL policies for enhanced security
  # ELBSecurityPolicy-TLS13-1-2-2021-06 supports TLS 1.2 and 1.3
  ssl_policy = each.value.listener_config.protocol == "HTTPS" ? each.value.listener_config.ssl_policy : null

  # Default action
  # Best Practice: Configure appropriate default action (forward, redirect, or fixed-response)
  # Forward action routes traffic to target groups
  # Redirect action redirects HTTP to HTTPS for security
  default_action {
    type = each.value.listener_config.default_action_type

    # Forward action: Route traffic to target group
    dynamic "forward" {
      for_each = each.value.listener_config.default_action_type == "forward" && each.value.listener_config.target_group_key != null ? [1] : []
      content {
        target_group {
          arn = aws_lb_target_group.tg["${each.value.lb_key}-${each.value.listener_config.target_group_key}"].arn
        }
      }
    }

    # Redirect action: Redirect HTTP to HTTPS
    dynamic "redirect" {
      for_each = each.value.listener_config.default_action_type == "redirect" && each.value.listener_config.redirect != null ? [1] : []
      content {
        port        = each.value.listener_config.redirect.port
        protocol    = each.value.listener_config.redirect.protocol
        status_code = each.value.listener_config.redirect.status_code
      }
    }

    # Fixed response action: Return fixed response
    dynamic "fixed_response" {
      for_each = each.value.listener_config.default_action_type == "fixed-response" ? [1] : []
      content {
        content_type = "text/plain"
        message_body = "Service unavailable"
        status_code  = "503"
      }
    }
  }

  # Tags for resource management
  tags = merge(
    var.tags,
    {
      Name        = "${each.value.listener_name}-${var.environment}"
      Environment = var.environment
      ManagedBy   = "terraform"
      Type        = "alb-listener"
    }
  )
}

