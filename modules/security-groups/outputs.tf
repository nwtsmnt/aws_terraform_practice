# Output definitions for Security Groups module
# These outputs allow other modules to reference the created security groups

output "security_group_ids" {
  description = "Map of team keys to security group IDs"
  value       = { for k, v in aws_security_group.teams : k => v.id }
}

output "security_group_arns" {
  description = "Map of team keys to security group ARNs"
  value       = { for k, v in aws_security_group.teams : k => v.arn }
}

output "security_groups" {
  description = "Complete information about all created security groups"
  value = {
    for k, v in aws_security_group.teams : k => {
      id          = v.id
      arn         = v.arn
      name        = v.name
      description = v.description
      vpc_id      = v.vpc_id
    }
  }
}

# Convenience outputs for each team (if needed for direct reference)
# These can be used when you know the team key and want direct access
output "security_group_by_name" {
  description = "Map of security group names to their IDs (for lookup by name)"
  value = {
    for k, v in aws_security_group.teams : v.name => v.id
  }
}

