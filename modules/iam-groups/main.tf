# IAM User Groups Module
# This module creates IAM groups for different teams following AWS best practices:
# - Groups are organised by job function/team
# - Groups use descriptive naming conventions
# - Groups are placed in organised paths for better management
# - All groups are tagged for resource management and cost tracking

# Create IAM groups for each team defined in the teams variable
# Best Practice: Use groups to manage permissions rather than assigning policies directly to users
# This simplifies permission management and ensures consistency across team members
# Note: IAM groups do not support tags directly in the AWS provider
# Tags will be applied via provider default_tags if configured at the provider level
resource "aws_iam_group" "teams" {
  for_each = var.teams

  # Group name follows pattern: {team_name}-{environment}
  # Example: DevOpsTeam-dev, SalesTeam-dev
  # Best Practice: Use descriptive naming that includes environment for multi-environment setups
  name = "${each.value.name}-${var.environment}"
  
  # Path for organising groups in IAM console
  # Best Practice: Use paths to organise resources (/groups/, /users/, etc.)
  # This helps with resource organisation and makes the IAM console more manageable
  path = each.value.path
}

# Optional: MFA Enforcement Policy
# Best Practice: Enforce MFA for enhanced security, especially for groups with elevated privileges
# This policy denies all actions unless MFA is present
resource "aws_iam_group_policy" "mfa_enforcement" {
  for_each = var.enable_mfa_enforcement ? var.teams : {}

  name  = "${each.value.name}-mfa-enforcement"
  group = aws_iam_group.teams[each.key].name

  # Policy that requires MFA for all actions
  # Condition: aws:MultiFactorAuthPresent must be true
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "DenyAllAccessWithoutMFA"
        Effect = "Deny"
        Action = "*"
        Resource = "*"
        Condition = {
          BoolIfExists = {
            "aws:MultiFactorAuthPresent" = "false"
          }
        }
      }
    ]
  })
}

