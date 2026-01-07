# Output definitions for Auto-Scaling Module
# These outputs allow other modules to reference the created Auto Scaling Groups

output "autoscaling_group_names" {
  description = "Map of ASG keys to Auto Scaling Group names"
  value       = { for k, v in aws_autoscaling_group.asg : k => v.name }
}

output "autoscaling_group_arns" {
  description = "Map of ASG keys to Auto Scaling Group ARNs"
  value       = { for k, v in aws_autoscaling_group.asg : k => v.arn }
}

output "launch_template_ids" {
  description = "Map of ASG keys to Launch Template IDs"
  value       = { for k, v in aws_launch_template.asg : k => v.id }
}

output "launch_template_latest_versions" {
  description = "Map of ASG keys to Launch Template latest versions"
  value       = { for k, v in aws_launch_template.asg : k => v.latest_version }
}

output "autoscaling_groups" {
  description = "Complete information about all created Auto Scaling Groups"
  value = {
    for k, v in aws_autoscaling_group.asg : k => {
      name                = v.name
      arn                 = v.arn
      min_size            = v.min_size
      max_size            = v.max_size
      desired_capacity    = v.desired_capacity
      health_check_type   = v.health_check_type
      vpc_zone_identifier = v.vpc_zone_identifier
      target_group_arns   = v.target_group_arns
    }
  }
}

output "scaling_policy_arns" {
  description = "Map of ASG keys to scaling policy ARNs (scale-out and scale-in)"
  value = {
    for k, v in var.autoscaling_groups : k => {
      scale_out = v.scaling_policies != null ? aws_autoscaling_policy.scale_out[k].arn : null
      scale_in  = v.scaling_policies != null ? aws_autoscaling_policy.scale_in[k].arn : null
    }
  }
}

output "cloudwatch_alarm_names" {
  description = "Map of ASG keys to CloudWatch alarm names"
  value = {
    for k, v in var.autoscaling_groups : k => {
      cpu_high = v.scaling_policies != null ? aws_cloudwatch_metric_alarm.cpu_high[k].alarm_name : null
      cpu_low  = v.scaling_policies != null ? aws_cloudwatch_metric_alarm.cpu_low[k].alarm_name : null
    }
  }
}

