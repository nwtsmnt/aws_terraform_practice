# Compute Module

This module creates EC2 instances for different teams with proper configuration, following AWS and Terraform best practices for compute resources.

## Overview

This module implements the following best practices:
- **IAM Instance Profiles**: Instances use IAM roles instead of embedded credentials
- **Security Groups**: Proper network security with team-specific rules
- **Subnet Placement**: Instances placed in appropriate subnets (public/private)
- **IMDSv2**: Instance Metadata Service Version 2 enabled for enhanced security
- **Encryption**: Root volumes encrypted by default
- **Monitoring**: Optional detailed monitoring for performance tracking

## Usage

```hcl
module "compute" {
  source = "./modules/compute"

  environment = "dev"

  instances = {
    sales = {
      name                 = "SalesTeam"
      description          = "EC2 instance for Sales team"
      ami_id               = data.aws_ami.amazon_linux.id
      instance_type        = "t3.medium"
      subnet_id            = module.network.public_subnet_ids[0]
      security_group_id    = module.security_groups.security_group_ids["sales"]
      iam_instance_profile = module.iam_roles.instance_profile_names["sales"]
      associate_public_ip  = true
      monitoring           = false
    }
  }

  tags = local.tags
}
```

## Inputs

| Name | Type | Description | Default | Required |
|------|------|-------------|---------|----------|
| `environment` | `string` | The deployment environment (e.g., dev, staging, prod) | - | yes |
| `instances` | `map(object)` | Map of EC2 instance configurations for each team | `{}` | no |
| `tags` | `map(string)` | Common tags to apply to all EC2 instances | `{}` | no |

### Instance Object Structure

Each instance in the `instances` map should have the following structure:

```hcl
{
  name                 = string           # Instance name (e.g., "SalesTeam")
  description          = string           # Description of instance purpose
  ami_id               = string           # AMI ID for the instance
  instance_type        = string           # Instance type (e.g., "t3.medium")
  subnet_id            = string           # Subnet ID where instance will be deployed
  security_group_id    = string           # Security group ID to associate
  iam_instance_profile = string           # IAM instance profile name
  associate_public_ip  = optional(bool)   # Associate public IP (default: false)
  monitoring           = optional(bool)   # Enable detailed monitoring (default: false)
  user_data            = optional(string)  # User data script (default: null)
  key_name            = optional(string)  # Key pair name for SSH (default: null)
  metadata_options    = optional(object)  # IMDS configuration
  root_block_device   = optional(object)  # Root volume configuration
}
```

## Outputs

| Name | Description |
|------|-------------|
| `instance_ids` | Map of team keys to EC2 instance IDs |
| `instance_arns` | Map of team keys to EC2 instance ARNs |
| `instance_public_ips` | Map of team keys to public IP addresses |
| `instance_private_ips` | Map of team keys to private IP addresses |
| `instance_public_dns` | Map of team keys to public DNS names |
| `instance_private_dns` | Map of team keys to private DNS names |
| `instances` | Complete information about all created EC2 instances |

## Example Output

```hcl
instance_ids = {
  sales = "i-0123456789abcdef0"
  devops = "i-0987654321fedcba0"
}

instance_public_ips = {
  sales = "203.0.113.10"
  devops = "203.0.113.11"
}
```

## Best Practices Implemented

1. **IAM Instance Profiles**: Instances use IAM roles for secure AWS service access
2. **IMDSv2**: Instance Metadata Service Version 2 required for enhanced security
3. **Encryption**: Root volumes encrypted by default
4. **Subnet Placement**: Instances placed in appropriate subnets based on requirements
5. **Security Groups**: Team-specific security groups for network isolation
6. **Descriptive Naming**: Consistent naming pattern with environment
7. **Proper Tagging**: All resources tagged for management
8. **Modular Design**: Reusable across environments

## Instance Metadata Service (IMDS)

The module configures IMDSv2 by default, which provides enhanced security:
- **Session-oriented requests**: Uses tokens instead of simple HTTP requests
- **Protection against SSRF**: Prevents Server-Side Request Forgery attacks
- **Hop limit**: Restricts metadata access to the instance only

Configuration:
```hcl
metadata_options = {
  http_endpoint               = "enabled"
  http_tokens                 = "required"  # IMDSv2 required
  http_put_response_hop_limit = 1
  instance_metadata_tags      = "disabled"
}
```

## Root Block Device Configuration

All instances have encrypted root volumes by default:
- **Volume Type**: gp3 (General Purpose SSD)
- **Encryption**: Enabled (AWS-managed KMS key)
- **Delete on Termination**: Enabled (default)

Example configuration:
```hcl
root_block_device = {
  volume_type           = "gp3"
  volume_size           = 20
  encrypted             = true
  delete_on_termination = true
}
```

## Team-Specific Instances

The module creates instances for the following teams:

1. **SalesTeam**: Public subnet, public IP, t3.medium
2. **ComplianceTeam**: Private subnet, NAT Gateway access, t3.small
3. **D-TransformationTeam**: Private subnet, larger volume (30GB), t3.medium
4. **DevOpsTeam**: Public subnet, public IP, t3.medium
5. **RedTeam**: Private subnet, limited access, t3.small
6. **AdministrativeTeam**: Private subnet, monitoring enabled, t3.medium

## Instance Types

| Type | vCPU | Memory | Use Case |
|------|------|--------|----------|
| t3.small | 2 | 2 GB | Light workloads, testing |
| t3.medium | 2 | 4 GB | General purpose, web servers |
| t3.large | 2 | 8 GB | Applications, databases |

## Notes

- Instances in public subnets require `associate_public_ip = true`
- Instances in private subnets use NAT Gateway for internet access
- IAM instance profiles are required for instances to access AWS services
- IMDSv2 is required for enhanced security (cannot be disabled)
- Root volumes are encrypted by default and cannot be changed after creation
- User data scripts can be used for instance bootstrap and configuration

## Related Resources

After creating instances, you may want to:
- Attach EBS volumes to instances
- Configure auto-scaling groups
- Set up load balancers
- Monitor instance performance with CloudWatch
- Use AWS Systems Manager for secure access (instead of SSH)

