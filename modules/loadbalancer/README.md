# Load Balancer Module

This module creates Application Load Balancers with target groups and listeners following AWS and Terraform best practices for Layer 7 load balancing.

## Overview

This module implements the following best practices:
- **Application Load Balancer**: Layer 7 load balancing for HTTP/HTTPS traffic
- **Target Groups**: Proper health checks and target registration
- **Listeners**: HTTP and HTTPS listeners with proper SSL/TLS configuration
- **Security Groups**: Restrictive security group rules for load balancer
- **Access Logs**: Optional access logging for monitoring and troubleshooting

## Usage

```hcl
module "loadbalancer" {
  source = "./modules/loadbalancer"

  environment = "dev"
  vpc_id      = module.network.vpc_id

  load_balancers = {
    sales = {
      name        = "SalesTeam-ALB"
      description = "Application Load Balancer for Sales team"
      internal    = false
      subnet_ids  = module.network.public_subnet_ids
      security_group_id = module.security_groups.security_group_ids["loadbalancer"]
      target_groups = {
        web = {
          name     = "SalesTeam-Web"
          port     = 80
          protocol = "HTTP"
        }
      }
      listeners = {
        http = {
          name                = "HTTP"
          port                = 80
          protocol            = "HTTP"
          default_action_type = "forward"
          target_group_key   = "web"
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
| `vpc_id` | `string` | The ID of the VPC where the load balancer will be deployed | - | yes |
| `load_balancers` | `map(object)` | Map of Application Load Balancer configurations | `{}` | no |
| `tags` | `map(string)` | Common tags to apply to all load balancer resources | `{}` | no |

### Load Balancer Object Structure

Each load balancer in the `load_balancers` map should have the following structure:

```hcl
{
  name        = string
  description = string
  internal    = optional(bool)
  subnet_ids  = list(string)
  security_group_id = string
  target_groups = map(object({
    name     = string
    port     = number
    protocol = optional(string)
    health_check = optional(object)
    target_type = optional(string)
    deregistration_delay = optional(number)
    stickiness = optional(object)
  }))
  listeners = map(object({
    name                = string
    port                = number
    protocol            = string
    certificate_arn     = optional(string)
    ssl_policy         = optional(string)
    default_action_type = optional(string)
    target_group_key   = optional(string)
    redirect           = optional(object)
  }))
}
```

## Outputs

| Name | Description |
|------|-------------|
| `load_balancer_arns` | Map of LB keys to Application Load Balancer ARNs |
| `load_balancer_dns_names` | Map of LB keys to Application Load Balancer DNS names |
| `load_balancer_zone_ids` | Map of LB keys to Application Load Balancer zone IDs |
| `target_group_arns` | Map of target group keys to target group ARNs |
| `target_group_names` | Map of target group keys to target group names |
| `listener_arns` | Map of listener keys to listener ARNs |
| `load_balancers` | Complete information about all created load balancers |
| `target_groups` | Complete information about all created target groups |

## Best Practices Implemented

1. **Application Load Balancer**: Layer 7 load balancing for HTTP/HTTPS traffic
2. **Target Groups**: Proper health checks and target registration
3. **Health Checks**: Configurable health check settings for target monitoring
4. **Listeners**: HTTP and HTTPS listeners with proper routing
5. **SSL/TLS**: Modern SSL policies for HTTPS listeners
6. **Security Groups**: Restrictive security group rules
7. **Access Logs**: Optional access logging for monitoring
8. **Proper Tagging**: All resources tagged for management

## Health Checks

Target groups include configurable health checks:
- **Path**: Health check path (default: "/")
- **Interval**: Time between health checks (default: 30 seconds)
- **Timeout**: Time to wait for response (default: 5 seconds)
- **Healthy Threshold**: Consecutive successful checks (default: 2)
- **Unhealthy Threshold**: Consecutive failed checks (default: 2)
- **Matcher**: HTTP status codes indicating healthy (default: "200")

## Listeners

Listeners support three action types:
1. **Forward**: Route traffic to target group
2. **Redirect**: Redirect HTTP to HTTPS
3. **Fixed Response**: Return fixed response

## SSL/TLS Configuration

For HTTPS listeners:
- **Certificate ARN**: Required ACM certificate ARN
- **SSL Policy**: Modern SSL policy (ELBSecurityPolicy-TLS13-1-2-2021-06)
- Supports TLS 1.2 and 1.3

## Target Group Configuration

- **Target Type**: "instance" for EC2 instances, "ip" for IP addresses
- **Deregistration Delay**: Time to wait before deregistering targets (default: 300 seconds)
- **Stickiness**: Optional session stickiness for stateful applications

## Integration with Auto Scaling Groups

Target groups can be attached to Auto Scaling Groups:
```hcl
target_group_arns = [module.loadbalancer.target_group_arns["sales-web"]]
```

This allows the Auto Scaling Group to automatically register/deregister instances with the target group.

## Notes

- Load balancers must be placed in public subnets for internet-facing access
- Security groups must allow HTTP (80) and HTTPS (443) from internet
- Target groups require proper health check configuration
- HTTPS listeners require ACM certificate ARN
- Access logs require S3 bucket configuration
- Load balancers support HTTP/2 for improved performance

## Related Resources

After creating load balancers, you may want to:
- Attach target groups to Auto Scaling Groups
- Configure SSL certificates for HTTPS listeners
- Enable access logs for monitoring
- Set up CloudWatch alarms for load balancer metrics
- Configure WAF rules for additional security

