# Security Groups Module

This module creates security groups for different teams within the organisation, following AWS and Terraform best practices for network security.

## Overview

This module implements the following best practices:
- **Principle of Least Privilege**: Only allow necessary inbound and outbound traffic
- **Descriptive naming**: Security groups named using pattern: `{TeamName}-{Environment}`
- **Comprehensive documentation**: All rules include descriptions for auditability
- **Flexible configuration**: Support for CIDR blocks, security group references, and self-references
- **Dynamic rules**: Use dynamic blocks to handle variable numbers of ingress/egress rules

## Usage

```hcl
module "security_groups" {
  source = "./modules/security-groups"

  vpc_id      = module.network.vpc_id
  vpc_cidr    = "10.0.0.0/16"
  environment = "dev"

  security_groups = {
    sales = {
      name        = "SalesTeam"
      description = "Security group for Sales team"
      ingress = [
        {
          description = "Allow HTTP from internet"
          from_port   = 80
          to_port     = 80
          protocol    = "tcp"
          cidr_blocks = ["0.0.0.0/0"]
        }
      ]
      egress = [
        {
          description = "Allow all outbound"
          from_port   = 0
          to_port     = 0
          protocol    = "-1"
          cidr_blocks = ["0.0.0.0/0"]
        }
      ]
    }
  }

  tags = local.tags
}
```

## Inputs

| Name | Type | Description | Default | Required |
|------|------|-------------|---------|----------|
| `vpc_id` | `string` | The ID of the VPC where security groups will be created | - | yes |
| `vpc_cidr` | `string` | CIDR block of the VPC for allowing internal traffic | - | yes |
| `environment` | `string` | The deployment environment (e.g., dev, staging, prod) | - | yes |
| `security_groups` | `map(object)` | Map of security group configurations for each team | `{}` | no |
| `tags` | `map(string)` | Common tags to apply to all security groups | `{}` | no |

### Security Group Object Structure

Each security group in the `security_groups` map should have the following structure:

```hcl
{
  name        = string           # Team name (e.g., "SalesTeam")
  description = string           # Description of the security group's purpose
  ingress = list(object({        # Inbound rules
    description      = string
    from_port        = number
    to_port          = number
    protocol         = string    # "tcp", "udp", "icmp", "-1" for all
    cidr_blocks      = optional(list(string), [])
    ipv6_cidr_blocks = optional(list(string), [])
    security_groups  = optional(list(string), [])  # Reference other SGs
    self             = optional(bool, false)      # Allow from same SG
  }))
  egress = list(object({         # Outbound rules (same structure as ingress)
    description      = string
    from_port        = number
    to_port          = number
    protocol         = string
    cidr_blocks      = optional(list(string), [])
    ipv6_cidr_blocks = optional(list(string), [])
    security_groups  = optional(list(string), [])
    self             = optional(bool, false)
  }))
}
```

## Outputs

| Name | Description |
|------|-------------|
| `security_group_ids` | Map of team keys to security group IDs |
| `security_group_arns` | Map of team keys to security group ARNs |
| `security_groups` | Complete information about all created security groups |
| `security_group_by_name` | Map of security group names to their IDs (for lookup) |

## Example Output

```hcl
security_group_ids = {
  sales = "sg-0123456789abcdef0"
  devops = "sg-0987654321fedcba0"
}

security_groups = {
  sales = {
    id          = "sg-0123456789abcdef0"
    arn         = "arn:aws:ec2:region:account:security-group/sg-0123456789abcdef0"
    name        = "SalesTeam-dev"
    description = "Security group for Sales team"
    vpc_id      = "vpc-0123456789abcdef0"
  }
}
```

## Best Practices Implemented

1. **Least Privilege**: Rules are defined to allow only necessary traffic
2. **Descriptive Naming**: Security groups follow a consistent naming pattern
3. **Comprehensive Documentation**: All rules include descriptions for auditability
4. **Flexible Configuration**: Support for multiple rule types (CIDR, SG references, self)
5. **Dynamic Rules**: Use dynamic blocks for variable numbers of rules
6. **Proper Tagging**: All resources are tagged for management and cost tracking
7. **Lifecycle Management**: `create_before_destroy` prevents service interruption

## Team-Specific Security Groups

The module creates security groups for the following teams:

1. **SalesTeam**: Public-facing with HTTP/HTTPS access from internet
2. **ComplianceTeam**: Isolated with restricted VPC-only access
3. **D-TransformationTeam**: Data processing with database access
4. **DevOpsTeam**: Deployment and management access
5. **RedTeam**: Security testing with limited access
6. **AdministrativeTeam**: Full administrative access

## Common Protocols and Ports

| Service | Protocol | Port | Description |
|---------|----------|------|-------------|
| HTTP | TCP | 80 | Web traffic |
| HTTPS | TCP | 443 | Secure web traffic |
| SSH | TCP | 22 | Secure shell access |
| RDP | TCP | 3389 | Remote Desktop Protocol |
| MySQL | TCP | 3306 | MySQL database |
| PostgreSQL | TCP | 5432 | PostgreSQL database |
| DNS | UDP | 53 | Domain name resolution |

## Notes

- Security groups are stateful: if you allow inbound traffic, the response is automatically allowed
- AWS allows up to 60 rules per security group (inbound + outbound combined)
- Security group rules are evaluated in order, but all rules are permissive (allow-based)
- Use security group references instead of CIDR blocks when possible for better security
- Regularly audit security group rules to ensure they align with current requirements

## Related Resources

After creating security groups, you may want to:
- Attach security groups to EC2 instances
- Create security group rules for inter-SG communication
- Review and audit security group rules regularly
- Use AWS Config to monitor security group compliance

