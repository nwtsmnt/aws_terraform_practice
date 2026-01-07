# Auto-Scaling Module
# This module creates Launch Templates, Auto Scaling Groups, and scaling policies
# Following AWS best practices:
# - Launch Templates: Use Launch Templates instead of Launch Configurations (AWS recommendation)
# - Scaling Policies: Implement scale-out and scale-in policies based on CloudWatch metrics
# - Health Checks: Configure proper health checks (EC2 or ELB)
# - Cooldown Periods: Prevent rapid scaling oscillations
# - Lifecycle Management: Ignore desired_capacity changes to respect dynamic scaling

# ============================================================================
# LAUNCH TEMPLATES
# ============================================================================

# Create Launch Templates for each Auto Scaling Group
# Best Practice: Use Launch Templates instead of Launch Configurations
# Launch Templates provide more features and are the recommended approach by AWS
# They support versioning, instance metadata options, and more flexible configuration
resource "aws_launch_template" "asg" {
  for_each = var.autoscaling_groups

  # Launch template name follows pattern: {asg_name}-{environment}
  # Example: SalesTeam-ASG-dev
  name_prefix   = "${each.value.name}-${var.environment}-"
  image_id      = each.value.launch_template.ami_id
  instance_type = each.value.launch_template.instance_type

  # Network configuration
  # Best Practice: Use network_interfaces block for VPC instances
  # This provides better control over network settings
  network_interfaces {
    associate_public_ip_address = each.value.launch_template.associate_public_ip
    security_groups             = [each.value.launch_template.security_group_id]
  }

  # IAM instance profile
  # Best Practice: Use IAM instance profiles for secure AWS service access
  # This allows instances to assume IAM roles without embedding credentials
  iam_instance_profile {
    name = each.value.launch_template.iam_instance_profile
  }

  # User data for instance bootstrap
  # Best Practice: Use user data to configure instances at launch
  # This can include software installation, configuration, and startup scripts
  user_data = each.value.launch_template.user_data != null ? base64encode(each.value.launch_template.user_data) : null

  # Key pair for SSH access
  # Best Practice: Use key pairs for secure SSH access
  # Note: In production, consider using AWS Systems Manager Session Manager instead
  key_name = each.value.launch_template.key_name

  # Instance Metadata Service (IMDS) configuration
  # Best Practice: Require IMDSv2 for enhanced security
  # IMDSv2 uses session-oriented requests with tokens, preventing SSRF attacks
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required" # IMDSv2 required
    http_put_response_hop_limit = 1
    instance_metadata_tags      = "disabled"
  }

  # Root block device configuration
  # Best Practice: Encrypt root volumes and configure appropriate size and type
  # Encryption protects data at rest, and gp3 provides cost-effective performance
  block_device_mappings {
    device_name = "/dev/xvda"

    ebs {
      volume_type           = each.value.launch_template.root_block_device.volume_type
      volume_size           = each.value.launch_template.root_block_device.volume_size
      encrypted             = each.value.launch_template.root_block_device.encrypted
      delete_on_termination = true
    }
  }

  # Tags for resource management
  # Best Practice: Tag all resources for better organisation and management
  tag_specifications {
    resource_type = "instance"
    tags = merge(
      var.tags,
      {
        Name        = "${each.value.name}-${var.environment}"
        Environment = var.environment
        ManagedBy   = "terraform"
        Type        = "asg-instance"
        Description = each.value.description
      }
    )
  }

  # Tags for launch template itself
  tags = merge(
    var.tags,
    {
      Name        = "${each.value.name}-${var.environment}-launch-template"
      Environment = var.environment
      ManagedBy   = "terraform"
      Type        = "launch-template"
    }
  )

  # Lifecycle configuration
  # Best Practice: Create new template before destroying old one
  lifecycle {
    create_before_destroy = true
  }
}

# ============================================================================
# AUTO SCALING GROUPS
# ============================================================================

# Create Auto Scaling Groups for each configuration
# Best Practice: Auto Scaling Groups manage instance lifecycle automatically
# They ensure the desired number of healthy instances are running at all times
resource "aws_autoscaling_group" "asg" {
  for_each = var.autoscaling_groups

  # Auto Scaling Group name follows pattern: {asg_name}-{environment}
  # Example: SalesTeam-ASG-dev
  name = "${each.value.name}-${var.environment}"

  # Launch Template configuration
  # Best Practice: Use Launch Templates with $Latest version for automatic updates
  launch_template {
    id      = aws_launch_template.asg[each.key].id
    version = "$Latest"
  }

  # Subnet configuration
  # Best Practice: Use multiple subnets across availability zones for high availability
  # This ensures instances are distributed across AZs for fault tolerance
  vpc_zone_identifier = each.value.asg_config.subnet_ids

  # Capacity configuration
  # Best Practice: Set appropriate min, max, and desired capacity
  # This ensures adequate capacity while controlling costs
  min_size         = each.value.asg_config.min_size
  max_size         = each.value.asg_config.max_size
  desired_capacity = each.value.asg_config.desired_capacity

  # Health check configuration
  # Best Practice: Use ELB health checks when integrated with load balancer
  # EC2 health checks monitor instance status, ELB checks application health
  health_check_type         = each.value.asg_config.health_check_type
  health_check_grace_period = each.value.asg_config.health_check_grace_period

  # Target group configuration (for load balancer integration)
  # Best Practice: Attach ASG to target groups for load balancer integration
  # This allows the load balancer to route traffic to ASG instances
  target_group_arns = each.value.asg_config.target_group_arns

  # Wait for capacity
  # Best Practice: Wait for instances to be healthy before considering deployment complete
  wait_for_capacity_timeout = each.value.asg_config.wait_for_capacity_timeout

  # Tags for instances launched by ASG
  # Best Practice: Use propagate_at_launch to tag all instances automatically
  dynamic "tag" {
    for_each = merge(
      var.tags,
      {
        Name        = "${each.value.name}-${var.environment}"
        Environment = var.environment
        ManagedBy   = "terraform"
        Type        = "asg-instance"
        Description = each.value.description
      }
    )
    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = true
    }
  }

  # Lifecycle configuration
  # Best Practice: Ignore desired_capacity changes to respect dynamic scaling
  # This prevents Terraform from overriding Auto Scaling decisions
  lifecycle {
    ignore_changes = [desired_capacity, target_group_arns]
  }
}

# ============================================================================
# SCALING POLICIES
# ============================================================================

# Scale-out policy: Add instances when load increases
# Best Practice: Scale out when CPU utilisation exceeds threshold
# This ensures adequate capacity during high demand periods
resource "aws_autoscaling_policy" "scale_out" {
  for_each = {
    for k, v in var.autoscaling_groups : k => v
    if v.scaling_policies != null
  }

  name                   = "${each.value.name}-${var.environment}-scale-out"
  autoscaling_group_name = aws_autoscaling_group.asg[each.key].name
  adjustment_type        = "ChangeInCapacity"
  scaling_adjustment     = each.value.scaling_policies.scale_out.adjustment
  cooldown               = each.value.scaling_policies.scale_out.cooldown
  policy_type            = "SimpleScaling"
}

# Scale-in policy: Remove instances when load decreases
# Best Practice: Scale in when CPU utilisation drops below threshold
# This reduces costs during low demand periods
resource "aws_autoscaling_policy" "scale_in" {
  for_each = {
    for k, v in var.autoscaling_groups : k => v
    if v.scaling_policies != null
  }

  name                   = "${each.value.name}-${var.environment}-scale-in"
  autoscaling_group_name = aws_autoscaling_group.asg[each.key].name
  adjustment_type        = "ChangeInCapacity"
  scaling_adjustment     = each.value.scaling_policies.scale_in.adjustment
  cooldown               = each.value.scaling_policies.scale_in.cooldown
  policy_type            = "SimpleScaling"
}

# ============================================================================
# CLOUDWATCH ALARMS FOR SCALING
# ============================================================================

# CloudWatch alarm for scale-out (high CPU utilisation)
# Best Practice: Use CloudWatch alarms to trigger scaling policies
# This provides automated response to changing load conditions
resource "aws_cloudwatch_metric_alarm" "cpu_high" {
  for_each = {
    for k, v in var.autoscaling_groups : k => v
    if v.scaling_policies != null
  }

  alarm_name          = "${each.value.name}-${var.environment}-cpu-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = each.value.scaling_policies.scale_out.evaluation_periods
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = each.value.scaling_policies.scale_out.period
  statistic           = "Average"
  threshold           = each.value.scaling_policies.scale_out.cpu_threshold
  alarm_description   = "Scale out when CPU utilisation exceeds ${each.value.scaling_policies.scale_out.cpu_threshold}%"
  alarm_actions       = [aws_autoscaling_policy.scale_out[each.key].arn]

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.asg[each.key].name
  }

  tags = merge(
    var.tags,
    {
      Name        = "${each.value.name}-${var.environment}-cpu-high-alarm"
      Environment = var.environment
      ManagedBy   = "terraform"
      Type        = "cloudwatch-alarm"
    }
  )
}

# CloudWatch alarm for scale-in (low CPU utilisation)
# Best Practice: Scale in when CPU drops below threshold to optimise costs
# This ensures instances are removed when not needed
resource "aws_cloudwatch_metric_alarm" "cpu_low" {
  for_each = {
    for k, v in var.autoscaling_groups : k => v
    if v.scaling_policies != null
  }

  alarm_name          = "${each.value.name}-${var.environment}-cpu-low"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = each.value.scaling_policies.scale_in.evaluation_periods
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = each.value.scaling_policies.scale_in.period
  statistic           = "Average"
  threshold           = each.value.scaling_policies.scale_in.cpu_threshold
  alarm_description   = "Scale in when CPU utilisation drops below ${each.value.scaling_policies.scale_in.cpu_threshold}%"
  alarm_actions       = [aws_autoscaling_policy.scale_in[each.key].arn]

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.asg[each.key].name
  }

  tags = merge(
    var.tags,
    {
      Name        = "${each.value.name}-${var.environment}-cpu-low-alarm"
      Environment = var.environment
      ManagedBy   = "terraform"
      Type        = "cloudwatch-alarm"
    }
  )
}

