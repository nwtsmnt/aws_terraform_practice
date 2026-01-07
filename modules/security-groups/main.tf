# Security Groups Module
# This module creates security groups for different teams following AWS best practices:
# - Principle of Least Privilege: Only allow necessary traffic
# - Descriptive naming: Groups named with team and environment
# - Comprehensive documentation: All rules include descriptions
# - Flexible configuration: Support for CIDR blocks, security group references, and self-references

# Create security groups for each team defined in the security_groups variable
# Best Practice: Use security groups as virtual firewalls to control traffic at the instance level
# Each team gets its own security group with team-specific rules
resource "aws_security_group" "teams" {
  for_each = var.security_groups

  # Security group name follows pattern: {team_name}-{environment}
  # Example: SalesTeam-dev, ComplianceTeam-dev
  # Best Practice: Include environment in name for multi-environment deployments
  name        = "${each.value.name}-${var.environment}"
  description = each.value.description
  vpc_id      = var.vpc_id

  # Dynamic ingress rules block
  # Best Practice: Use dynamic blocks to handle variable numbers of rules
  # This allows flexible configuration without hardcoding rule counts
  dynamic "ingress" {
    for_each = each.value.ingress
    content {
      description      = ingress.value.description
      from_port        = ingress.value.from_port
      to_port          = ingress.value.to_port
      protocol         = ingress.value.protocol
      cidr_blocks      = ingress.value.cidr_blocks
      ipv6_cidr_blocks = ingress.value.ipv6_cidr_blocks
      # Support for security group references (for inter-SG communication)
      # Best Practice: Use security group references instead of CIDR blocks when possible
      # This provides better security and automatic updates when SG changes
      security_groups = ingress.value.security_groups
      # Support for self-references (allow traffic from same security group)
      self = ingress.value.self
    }
  }

  # Dynamic egress rules block
  # Best Practice: Explicitly define egress rules rather than allowing all outbound traffic
  # This follows the principle of least privilege
  dynamic "egress" {
    for_each = each.value.egress
    content {
      description      = egress.value.description
      from_port        = egress.value.from_port
      to_port          = egress.value.to_port
      protocol         = egress.value.protocol
      cidr_blocks      = egress.value.cidr_blocks
      ipv6_cidr_blocks = egress.value.ipv6_cidr_blocks
      # Support for security group references
      security_groups = egress.value.security_groups
      # Support for self-references
      self = egress.value.self
    }
  }

  # Tags for resource management and cost tracking
  # Best Practice: Tag all resources for better organisation and management
  tags = merge(
    var.tags,
    {
      Name        = "${each.value.name}-${var.environment}"
      Team        = each.value.name
      Environment = var.environment
      ManagedBy   = "terraform"
      Type        = "security-group"
    }
  )

  # Ensure security groups are created before they can be referenced
  # This prevents circular dependencies when security groups reference each other
  lifecycle {
    create_before_destroy = true
  }
}

