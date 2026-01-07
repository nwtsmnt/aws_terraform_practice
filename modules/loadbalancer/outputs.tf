# Output definitions for Load Balancer Module
# These outputs allow other modules to reference the created load balancers and target groups

output "load_balancer_arns" {
  description = "Map of LB keys to Application Load Balancer ARNs"
  value       = { for k, v in aws_lb.alb : k => v.arn }
}

output "load_balancer_dns_names" {
  description = "Map of LB keys to Application Load Balancer DNS names"
  value       = { for k, v in aws_lb.alb : k => v.dns_name }
}

output "load_balancer_zone_ids" {
  description = "Map of LB keys to Application Load Balancer zone IDs"
  value       = { for k, v in aws_lb.alb : k => v.zone_id }
}

output "target_group_arns" {
  description = "Map of target group keys (lb_key-tg_key) to target group ARNs"
  value = {
    for k, v in aws_lb_target_group.tg : k => v.arn
  }
}

output "target_group_names" {
  description = "Map of target group keys (lb_key-tg_key) to target group names"
  value = {
    for k, v in aws_lb_target_group.tg : k => v.name
  }
}

output "listener_arns" {
  description = "Map of listener keys (lb_key-listener_key) to listener ARNs"
  value = {
    for k, v in aws_lb_listener.listener : k => v.arn
  }
}

output "load_balancers" {
  description = "Complete information about all created Application Load Balancers"
  value = {
    for k, v in aws_lb.alb : k => {
      arn      = v.arn
      dns_name = v.dns_name
      zone_id  = v.zone_id
      name     = v.name
    }
  }
}

output "target_groups" {
  description = "Complete information about all created target groups"
  value = {
    for k, v in aws_lb_target_group.tg : k => {
      arn  = v.arn
      name = v.name
      port = v.port
    }
  }
}

