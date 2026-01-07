# Auto-Scaling Module

This module creates Launch Templates, Auto Scaling Groups, and scaling policies following AWS and Terraform best practices for automatic capacity management.

## Overview

This module implements the following best practices:
- **Launch Templates**: Use Launch Templates instead of Launch Configurations (AWS recommendation)
- **Scaling Policies**: Implement scale-out and scale-in policies based on CloudWatch metrics
- **Health Checks**: Configure proper health checks (EC2 or ELB)
- **Cooldown Periods**: Prevent rapid scaling oscillations
- **Lifecycle Management**: Ignore desired_capacity changes to respect dynamic scaling

## Usage

```hcl
module "autoscaling" {
  source = "./modules/autoscaling"

  environment = "dev"

  autoscaling_groups = {
    sales = {
      name        = "SalesTeam-ASG"
      description = "Auto Scaling Group for Sales team"
      launch_template = {
        ami_id               = data.aws_ami.amazon_linux.id
        instance_type        = "t3.medium"
        security_group_id    = module.security_groups.security_group_ids["sales"]
        iam_instance_profile = module.iam_roles.instance_profile_names["sales"]
        associate_public_ip  = true
      }
      asg_config = {
        min_size         = 2
        max_size         = 10
        desired_capacity = 3
        subnet_ids       = module.network.public_subnet_ids
        health_check_type = "EC2"
      }
      scaling_policies = {
        scale_out = {
          cpu_threshold = 70
          adjustment   = 1
        }
        scale_in = {
          cpu_threshold = 30
          adjustment   = -1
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
| `autoscaling_groups` | `map(object)` | Map of Auto Scaling Group configurations | `{}` | no |
| `tags` | `map(string)` | Common tags to apply to all Auto Scaling resources | `{}` | no |

### Auto Scaling Group Object Structure

Each ASG in the `autoscaling_groups` map should have the following structure:

```hcl
{
  name        = string
  description = string
  launch_template = object({
    ami_id               = string
    instance_type        = string
    security_group_id    = string
    iam_instance_profile = string
    associate_public_ip  = optional(bool)
    user_data           = optional(string)
    key_name            = optional(string)
    root_block_device   = optional(object)
  })
  asg_config = object({
    min_size                  = number
    max_size                  = number
    desired_capacity          = number
    subnet_ids                = list(string)
    health_check_type         = optional(string)
    health_check_grace_period = optional(number)
    target_group_arns        = optional(list(string))
  })
  scaling_policies = optional(object({
    scale_out = optional(object)
    scale_in  = optional(object)
  }))
}
```

## Outputs

| Name | Description |
|------|-------------|
| `autoscaling_group_names` | Map of ASG keys to Auto Scaling Group names |
| `autoscaling_group_arns` | Map of ASG keys to Auto Scaling Group ARNs |
| `launch_template_ids` | Map of ASG keys to Launch Template IDs |
| `autoscaling_groups` | Complete information about all created Auto Scaling Groups |
| `scaling_policy_arns` | Map of ASG keys to scaling policy ARNs |
| `cloudwatch_alarm_names` | Map of ASG keys to CloudWatch alarm names |

## Best Practices Implemented

1. **Launch Templates**: Use Launch Templates instead of Launch Configurations
2. **Scaling Policies**: Automated scale-out and scale-in based on CPU metrics
3. **Health Checks**: Proper health check configuration (EC2 or ELB)
4. **Cooldown Periods**: Prevent rapid scaling oscillations
5. **Lifecycle Management**: Ignore desired_capacity to respect dynamic scaling
6. **IMDSv2**: Instance Metadata Service Version 2 required
7. **Encryption**: Root volumes encrypted by default
8. **Proper Tagging**: All resources tagged for management

## Scaling Policies

### Scale-Out Policy
- **Trigger**: CPU utilisation > 70% for 2 evaluation periods
- **Action**: Add 1 instance
- **Cooldown**: 300 seconds (5 minutes)

### Scale-In Policy
- **Trigger**: CPU utilisation < 30% for 2 evaluation periods
- **Action**: Remove 1 instance
- **Cooldown**: 300 seconds (5 minutes)

## Health Checks

- **EC2 Health Check**: Monitors instance status (default)
- **ELB Health Check**: Monitors application health (use when integrated with load balancer)
- **Grace Period**: 300 seconds (5 minutes) for instances to become healthy

## Lifecycle Management

The module uses `lifecycle.ignore_changes` for:
- `desired_capacity`: Respects dynamic scaling decisions
- `target_group_arns`: Prevents disassociation during updates

This ensures Terraform doesn't interfere with Auto Scaling operations.

## Notes

- Launch Templates support versioning and are AWS's recommended approach
- Scaling policies use SimpleScaling for predictable capacity changes
- CloudWatch alarms trigger scaling policies based on CPU metrics
- ASG automatically distributes instances across specified subnets
- Target groups can be attached for load balancer integration
- Cooldown periods prevent rapid scaling oscillations

## Related Resources

After creating Auto Scaling Groups, you may want to:
- Attach target groups for load balancer integration
- Monitor scaling activities in CloudWatch
- Adjust scaling thresholds based on actual load patterns
- Configure additional CloudWatch alarms for other metrics

