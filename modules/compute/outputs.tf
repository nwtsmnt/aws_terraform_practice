# Output definitions for Compute Module
# These outputs allow other modules to reference the created EC2 instances

output "instance_ids" {
  description = "Map of team keys to EC2 instance IDs"
  value       = { for k, v in aws_instance.teams : k => v.id }
}

output "instance_arns" {
  description = "Map of team keys to EC2 instance ARNs"
  value       = { for k, v in aws_instance.teams : k => v.arn }
}

output "instance_public_ips" {
  description = "Map of team keys to EC2 instance public IP addresses"
  value       = { for k, v in aws_instance.teams : k => v.public_ip }
}

output "instance_private_ips" {
  description = "Map of team keys to EC2 instance private IP addresses"
  value       = { for k, v in aws_instance.teams : k => v.private_ip }
}

output "instance_public_dns" {
  description = "Map of team keys to EC2 instance public DNS names"
  value       = { for k, v in aws_instance.teams : k => v.public_dns }
}

output "instance_private_dns" {
  description = "Map of team keys to EC2 instance private DNS names"
  value       = { for k, v in aws_instance.teams : k => v.private_dns }
}

output "instances" {
  description = "Complete information about all created EC2 instances"
  value = {
    for k, v in aws_instance.teams : k => {
      id                = v.id
      arn               = v.arn
      public_ip         = v.public_ip
      private_ip        = v.private_ip
      public_dns        = v.public_dns
      private_dns       = v.private_dns
      instance_type     = v.instance_type
      availability_zone = v.availability_zone
      subnet_id         = v.subnet_id
      vpc_security_group_ids = v.vpc_security_group_ids
      iam_instance_profile  = v.iam_instance_profile
    }
  }
}

