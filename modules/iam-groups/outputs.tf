# Output definitions for IAM User Groups module
# These outputs allow other modules to reference the created groups

output "group_names" {
  description = "Map of team keys to IAM group names"
  value       = { for k, v in aws_iam_group.teams : k => v.name }
}

output "group_arns" {
  description = "Map of team keys to IAM group ARNs"
  value       = { for k, v in aws_iam_group.teams : k => v.arn }
}

output "group_ids" {
  description = "Map of team keys to IAM group IDs"
  value       = { for k, v in aws_iam_group.teams : k => v.id }
}

output "groups" {
  description = "Complete information about all created IAM groups"
  value = {
    for k, v in aws_iam_group.teams : k => {
      name = v.name
      arn  = v.arn
      id   = v.id
      path = v.path
    }
  }
}

