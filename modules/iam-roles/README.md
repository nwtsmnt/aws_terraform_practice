# IAM Roles Module

This module creates IAM roles and instance profiles for EC2 instances, following AWS and Terraform best practices for identity and access management.

## Overview

This module implements the following best practices:
- **Principle of Least Privilege**: Only grant permissions necessary for each role's function
- **Separate Role and Policy Definitions**: Roles and policies are defined separately for clarity
- **Use Managed Policies When Possible**: Leverage AWS-managed policies to reduce maintenance
- **Instance Profiles**: Create instance profiles required for EC2 instances to assume roles
- **Precise Service Principals**: Use correct service principals (e.g., `ec2.amazonaws.com`) in trust policies

## Usage

```hcl
module "iam_roles" {
  source = "./modules/iam-roles"

  environment = "dev"

  roles = {
    sales = {
      name              = "SalesTeam"
      description       = "IAM role for Sales team"
      service_principal = "ec2.amazonaws.com"
      path              = "/"
      inline_policies = {
        "SalesReadOnlyPolicy" = {
          name = "SalesReadOnlyPolicy"
          policy = jsonencode({
            Version = "2012-10-17"
            Statement = [
              {
                Effect = "Allow"
                Action = ["s3:GetObject", "s3:ListBucket"]
                Resource = ["arn:aws:s3:::customer-data-*", "arn:aws:s3:::customer-data-*/*"]
              }
            ]
          })
        }
      }
    }
  }

  tags = local.tags
}
```

## Inputs

| Name | Type | Description | Default | Required |
|------|------|-------------|---------|----------|
| `environment` | `string` | The deployment environment (e.g., dev, staging, prod) | - | yes |
| `roles` | `map(object)` | Map of IAM role configurations for each team | `{}` | no |
| `tags` | `map(string)` | Common tags to apply to all IAM roles | `{}` | no |

### Role Object Structure

Each role in the `roles` map should have the following structure:

```hcl
{
  name              = string           # Role name (e.g., "SalesTeam")
  description       = string           # Description of the role's purpose
  service_principal = string           # Service that can assume role (e.g., "ec2.amazonaws.com")
  path              = optional(string) # IAM path (defaults to "/")
  managed_policy_arns = optional(list(string), [])  # AWS managed policy ARNs
  inline_policies = optional(map(object({           # Custom inline policies
    name   = string
    policy = string  # JSON policy document
  })), {})
}
```

## Outputs

| Name | Description |
|------|-------------|
| `role_arns` | Map of team keys to IAM role ARNs |
| `role_names` | Map of team keys to IAM role names |
| `role_ids` | Map of team keys to IAM role IDs |
| `instance_profile_arns` | Map of team keys to instance profile ARNs |
| `instance_profile_names` | Map of team keys to instance profile names |
| `roles` | Complete information about all created IAM roles |
| `instance_profiles` | Complete information about all created instance profiles |

## Example Output

```hcl
role_arns = {
  sales = "arn:aws:iam::123456789012:role/SalesTeam-dev"
  devops = "arn:aws:iam::123456789012:role/DevOpsTeam-dev"
}

instance_profile_names = {
  sales = "SalesTeam-dev-profile"
  devops = "DevOpsTeam-dev-profile"
}
```

## Best Practices Implemented

1. **Least Privilege**: Roles are granted only necessary permissions
2. **Separate Definitions**: Roles and policies are defined separately
3. **Managed Policies**: Use AWS-managed policies when possible
4. **Instance Profiles**: Automatically created for EC2 instance attachment
5. **Precise Principals**: Correct service principals in trust policies
6. **Descriptive Naming**: Consistent naming pattern with environment
7. **Proper Tagging**: All resources tagged for management
8. **Modular Design**: Reusable across environments

## Team-Specific Roles

The module creates roles for the following teams with specific permissions:

1. **D-TransformationTeam**: Read/write access to S3, DynamoDB, and CloudWatch Logs
2. **SalesTeam**: Read-only access to customer data and CloudWatch metrics
3. **ComplianceTeam**: Read-only access to audit logs, CloudTrail, and Config
4. **DevOpsTeam**: Full deployment access (EC2, S3, ECS, ECR, CodeDeploy)
5. **RedTeam**: Limited read access for security testing
6. **AdministrativeTeam**: Full administrative access (AdministratorAccess policy)

## IAM Policy Examples

### Read-Only Policy (Sales Team)
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": ["s3:GetObject", "s3:ListBucket"],
      "Resource": ["arn:aws:s3:::customer-data-*", "arn:aws:s3:::customer-data-*/*"]
    }
  ]
}
```

### Read/Write Policy (Data Transformation Team)
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": ["s3:GetObject", "s3:PutObject", "s3:DeleteObject", "s3:ListBucket"],
      "Resource": ["arn:aws:s3:::application-data-*", "arn:aws:s3:::application-data-*/*"]
    }
  ]
}
```

## Notes

- Instance profiles are required for EC2 instances to assume IAM roles
- Roles use `ec2.amazonaws.com` as the service principal for EC2 instances
- Managed policies are preferred over inline policies for reusable permissions
- Inline policies are used for team-specific, non-reusable permissions
- All roles follow the naming pattern: `{TeamName}-{Environment}`
- Instance profiles follow the pattern: `{TeamName}-{Environment}-profile`

## Related Resources

After creating roles, you may want to:
- Attach roles to EC2 instances using `iam_instance_profile` attribute
- Review and audit IAM policies regularly
- Use AWS IAM Access Analyzer to identify unused permissions
- Monitor role usage with CloudTrail

