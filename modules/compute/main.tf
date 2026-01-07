# Compute Module
# This module creates EC2 instances for different teams following AWS best practices:
# - IAM Roles: Instances use IAM instance profiles instead of embedded credentials
# - Security Groups: Proper network security with team-specific rules
# - Subnet Placement: Instances placed in appropriate subnets (public/private)
# - Metadata Service: IMDSv2 enabled for enhanced security
# - Encryption: Root volumes encrypted by default
# - Monitoring: Optional detailed monitoring for performance tracking
# Best Practice: AMI ID is passed as a variable from the root module
# This allows the root module to use data sources to fetch the latest AMI images

# Create EC2 instances for each team defined in the instances variable
# Best Practice: Use for_each to create multiple instances efficiently
# Each team gets its own instance with team-specific configuration
resource "aws_instance" "teams" {
  for_each = var.instances

  # Instance name follows pattern: {team_name}-{environment}
  # Example: SalesTeam-dev, ComplianceTeam-dev
  # Best Practice: Include environment in name for multi-environment deployments
  ami           = each.value.ami_id
  instance_type = each.value.instance_type
  subnet_id     = each.value.subnet_id

  # Associate public IP address
  # Best Practice: Only enable for instances in public subnets that need internet access
  # Sales team instances need public IPs, others use private subnets with NAT Gateway
  associate_public_ip_address = each.value.associate_public_ip

  # Security group association
  # Best Practice: Use vpc_security_group_ids instead of security_groups for VPC instances
  # This ensures proper VPC integration
  vpc_security_group_ids = [each.value.security_group_id]

  # IAM instance profile
  # Best Practice: Use IAM instance profiles instead of embedding credentials
  # This allows instances to assume IAM roles and access AWS services securely
  iam_instance_profile = each.value.iam_instance_profile

  # User data for instance bootstrap
  # Best Practice: Use user data to configure instances at launch
  # This can include software installation, configuration, and startup scripts
  user_data = each.value.user_data

  # Key pair for SSH access
  # Best Practice: Use key pairs for secure SSH access to instances
  # Note: In production, consider using AWS Systems Manager Session Manager instead
  key_name = each.value.key_name

  # Enable detailed monitoring
  # Best Practice: Enable monitoring for production instances to track performance
  # This provides 1-minute CloudWatch metrics instead of 5-minute default
  monitoring = each.value.monitoring

  # Instance Metadata Service (IMDS) configuration
  # Best Practice: Require IMDSv2 for enhanced security
  # IMDSv2 uses session-oriented requests with tokens, preventing SSRF attacks
  metadata_options {
    http_endpoint               = each.value.metadata_options.http_endpoint
    http_tokens                 = each.value.metadata_options.http_tokens
    http_put_response_hop_limit = each.value.metadata_options.http_put_response_hop_limit
    instance_metadata_tags      = each.value.metadata_options.instance_metadata_tags
  }

  # Root block device configuration
  # Best Practice: Encrypt root volumes and configure appropriate size and type
  # Encryption protects data at rest, and gp3 provides cost-effective performance
  root_block_device {
    volume_type           = each.value.root_block_device.volume_type
    volume_size           = each.value.root_block_device.volume_size
    encrypted             = each.value.root_block_device.encrypted
    delete_on_termination = each.value.root_block_device.delete_on_termination

    tags = merge(
      var.tags,
      {
        Name        = "${each.value.name}-${var.environment}-root"
        Environment = var.environment
        ManagedBy   = "terraform"
        Type        = "ebs-root-volume"
      }
    )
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
      Type        = "ec2-instance"
      Description = each.value.description
    }
  )

  # Lifecycle configuration
  # Best Practice: Prevent accidental deletion of critical instances
  # In production, consider adding create_before_destroy for zero-downtime updates
  lifecycle {
    create_before_destroy = false
  }
}

