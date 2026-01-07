# IAM User Groups Module

This module creates IAM user groups for different teams within the organisation, following AWS and Terraform best practices.

## Overview

This module implements the following best practices:
- **Group-based permission management**: Permissions are assigned to groups rather than individual users
- **Descriptive naming**: Groups are named using a consistent pattern: `{TeamName}-{Environment}`
- **Organised paths**: Groups are placed in `/groups/` path for better organisation in IAM console
- **MFA enforcement**: Optional MFA enforcement policy can be enabled for enhanced security
- **Least privilege**: Groups are created without policies initially; policies should be attached separately

## Usage

```hcl
module "iam_groups" {
  source = "./modules/iam-groups"

  environment = "dev"

  teams = {
    devops = {
      name        = "DevOpsTeam"
      path        = "/groups/"
      description = "Group for DevOps engineers"
    }
    sales = {
      name        = "SalesTeam"
      path        = "/groups/"
      description = "Group for sales team members"
    }
  }

  enable_mfa_enforcement = false
  tags                   = local.tags
}
```

## Inputs

| Name | Type | Description | Default | Required |
|------|------|-------------|---------|----------|
| `environment` | `string` | The deployment environment (e.g., dev, staging, prod) | - | yes |
| `teams` | `map(object)` | Map of team configurations to create IAM groups for | `{}` | no |
| `enable_mfa_enforcement` | `bool` | Whether to enforce MFA for group members | `false` | no |
| `tags` | `map(string)` | Common tags to apply to all IAM groups | `{}` | no |

### Teams Object Structure

Each team in the `teams` map should have the following structure:

```hcl
{
  name        = string           # Team name (e.g., "DevOpsTeam")
  path        = optional(string) # IAM path (defaults to "/groups/")
  description = optional(string) # Description of the group
}
```

## Outputs

| Name | Description |
|------|-------------|
| `group_names` | Map of team keys to IAM group names |
| `group_arns` | Map of team keys to IAM group ARNs |
| `group_ids` | Map of team keys to IAM group IDs |
| `groups` | Complete information about all created IAM groups |

## Example Output

```hcl
group_names = {
  devops = "DevOpsTeam-dev"
  sales  = "SalesTeam-dev"
}

group_arns = {
  devops = "arn:aws:iam::123456789012:group/groups/DevOpsTeam-dev"
  sales  = "arn:aws:iam::123456789012:group/groups/SalesTeam-dev"
}
```

## Best Practices Implemented

1. **Group-based Access Control**: Permissions are managed at the group level, not individual user level
2. **Consistent Naming**: Groups follow a predictable naming pattern for easier management
3. **Path Organisation**: Groups are organised using IAM paths for better console navigation
4. **MFA Support**: Optional MFA enforcement policy can be enabled for security
5. **Modular Design**: Module can be reused across different environments and projects

## Notes

- IAM groups do not support tags directly in the AWS provider
- Tags will be applied via provider `default_tags` if configured
- MFA enforcement policy denies all actions unless MFA is present
- Groups are created without policies; policies should be attached separately using `aws_iam_group_policy_attachment`

## Related Resources

After creating groups, you may want to:
- Attach IAM policies to groups using `aws_iam_group_policy_attachment`
- Create IAM users and add them to groups using `aws_iam_user_group_membership`
- Create custom IAM policies for each team based on their requirements

