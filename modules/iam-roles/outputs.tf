# Output definitions for IAM Roles module
# These outputs allow other modules to reference the created roles and instance profiles

output "role_arns" {
  description = "Map of team keys to IAM role ARNs"
  value       = { for k, v in aws_iam_role.teams : k => v.arn }
}

output "role_names" {
  description = "Map of team keys to IAM role names"
  value       = { for k, v in aws_iam_role.teams : k => v.name }
}

output "role_ids" {
  description = "Map of team keys to IAM role IDs"
  value       = { for k, v in aws_iam_role.teams : k => v.id }
}

output "instance_profile_arns" {
  description = "Map of team keys to IAM instance profile ARNs"
  value       = { for k, v in aws_iam_instance_profile.teams : k => v.arn }
}

output "instance_profile_names" {
  description = "Map of team keys to IAM instance profile names"
  value       = { for k, v in aws_iam_instance_profile.teams : k => v.name }
}

output "roles" {
  description = "Complete information about all created IAM roles"
  value = {
    for k, v in aws_iam_role.teams : k => {
      arn         = v.arn
      name        = v.name
      id          = v.id
      description = v.description
      path        = v.path
    }
  }
}

output "instance_profiles" {
  description = "Complete information about all created instance profiles"
  value = {
    for k, v in aws_iam_instance_profile.teams : k => {
      arn  = v.arn
      name = v.name
      id   = v.id
      path = v.path
    }
  }
}

