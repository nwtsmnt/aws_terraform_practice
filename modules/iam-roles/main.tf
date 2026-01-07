# IAM Roles Module
# This module creates IAM roles for EC2 instances following AWS best practices:
# - Principle of Least Privilege: Only grant necessary permissions
# - Separate Role and Policy Definitions: Roles and policies defined separately
# - Use Managed Policies When Possible: Leverage AWS-managed policies
# - Instance Profiles: Create instance profiles for EC2 to assume roles

# Data source for assume role policy document
# Best Practice: Use data sources to generate assume role policies dynamically
# This ensures the correct service principal is used (e.g., ec2.amazonaws.com for EC2 instances)
data "aws_iam_policy_document" "assume_role" {
  for_each = var.roles

  statement {
    effect = "Allow"

    # Define the service principal that can assume this role
    # For EC2 instances, this is "ec2.amazonaws.com"
    # Best Practice: Use precise service principals rather than wildcards
    principals {
      type        = "Service"
      identifiers = [each.value.service_principal]
    }

    # Action to allow: sts:AssumeRole
    # This allows the service to assume the role and obtain temporary credentials
    actions = ["sts:AssumeRole"]
  }
}

# Create IAM roles for each team defined in the roles variable
# Best Practice: Roles are created separately from policies for better organisation
# Each team gets its own role with team-specific permissions
resource "aws_iam_role" "teams" {
  for_each = var.roles

  # Role name follows pattern: {team_name}-{environment}
  # Example: SalesTeam-dev, D-TransformationTeam-dev
  # Best Practice: Include environment in name for multi-environment deployments
  name        = "${each.value.name}-${var.environment}"
  description = each.value.description
  path        = each.value.path

  # Assume role policy defines who can assume this role
  # Best Practice: Use data sources to generate policies dynamically
  assume_role_policy = data.aws_iam_policy_document.assume_role[each.key].json

  # Tags for resource management and cost tracking
  # Best Practice: Tag all resources for better organisation and management
  # Note: Avoid duplicate tag keys - var.tags may already contain some of these keys
  tags = merge(
    var.tags,
    {
      Name = "${each.value.name}-${var.environment}"
      Team = each.value.name
      Type = "iam-role"
    }
  )
}

# Attach AWS managed policies to roles
# Best Practice: Use managed policies when possible to reduce maintenance overhead
# Managed policies are maintained by AWS and updated automatically
resource "aws_iam_role_policy_attachment" "managed_policies" {
  for_each = {
    for pair in flatten([
      for role_key, role in var.roles : [
        for policy_arn in role.managed_policy_arns : {
          role_key   = role_key
          policy_arn = policy_arn
          policy_key = "${role_key}-${replace(policy_arn, "/", "-")}"
        }
      ]
    ]) : pair.policy_key => pair
  }

  role       = aws_iam_role.teams[each.value.role_key].name
  policy_arn = each.value.policy_arn
}

# Create inline policies for team-specific permissions
# Best Practice: Use inline policies only for team-specific, non-reusable permissions
# For reusable permissions, prefer managed policies or separate aws_iam_policy resources
resource "aws_iam_role_policy" "inline_policies" {
  for_each = {
    for pair in flatten([
      for role_key, role in var.roles : [
        for policy_key, policy in role.inline_policies : {
          role_key   = role_key
          policy_key = policy_key
          policy     = policy
          unique_key = "${role_key}-${policy_key}"
        }
      ]
    ]) : pair.unique_key => pair
  }

  name   = each.value.policy.name
  role   = aws_iam_role.teams[each.value.role_key].id
  policy = each.value.policy.policy
}

# Create instance profiles for EC2 instances
# Best Practice: Instance profiles are required for EC2 instances to assume IAM roles
# An instance profile is a container for an IAM role that can be attached to EC2 instances
resource "aws_iam_instance_profile" "teams" {
  for_each = var.roles

  # Instance profile name follows pattern: {team_name}-{environment}-profile
  # Example: SalesTeam-dev-profile
  name = "${each.value.name}-${var.environment}-profile"
  path = each.value.path
  role = aws_iam_role.teams[each.key].name

  # Tags for resource management
  # Note: Avoid duplicate tag keys - var.tags may already contain some of these keys
  tags = merge(
    var.tags,
    {
      Name = "${each.value.name}-${var.environment}-profile"
      Team = each.value.name
      Type = "iam-instance-profile"
    }
  )
}

