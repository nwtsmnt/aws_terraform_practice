# Storage Module
# This module creates S3 buckets and EBS volumes with encryption for customer data storage
# Following AWS best practices:
# - Encryption at rest: All data encrypted using SSE-S3 or SSE-KMS
# - Versioning: Enabled for S3 buckets to protect against accidental deletion
# - Lifecycle policies: Automate data lifecycle management
# - Public access blocking: Prevent accidental public exposure
# - Proper tagging: All resources tagged for management and cost tracking

# ============================================================================
# S3 BUCKETS
# ============================================================================

# Create S3 buckets for customer data storage
# Best Practice: Use S3 buckets for object storage with encryption and versioning
resource "aws_s3_bucket" "buckets" {
  for_each = var.s3_buckets

  # Bucket name follows pattern: {bucket_name}-{environment}
  # Example: customer-data-dev, audit-logs-dev
  # Best Practice: Include environment in name for multi-environment deployments
  bucket = "${each.value.name}-${var.environment}"

  # Tags for resource management and cost tracking
  tags = merge(
    var.tags,
    {
      Name        = "${each.value.name}-${var.environment}"
      Environment = var.environment
      ManagedBy   = "terraform"
      Type        = "s3-bucket"
      Description = each.value.description
    }
  )
}

# Enable versioning for S3 buckets
# Best Practice: Enable versioning to protect against accidental deletion and maintain object history
# Versioning allows recovery of previous versions of objects
resource "aws_s3_bucket_versioning" "buckets" {
  for_each = var.s3_buckets

  bucket = aws_s3_bucket.buckets[each.key].id

  versioning_configuration {
    status     = each.value.versioning_enabled ? "Enabled" : "Suspended"
    mfa_delete = each.value.mfa_delete ? "Enabled" : "Disabled"
  }
}

# Configure server-side encryption for S3 buckets
# Best Practice: Encrypt all data at rest using SSE-S3 (AES256) or SSE-KMS
# SSE-S3: AWS-managed encryption keys (simpler, no additional cost)
# SSE-KMS: Customer-managed encryption keys (more control, audit trail)
resource "aws_s3_bucket_server_side_encryption_configuration" "buckets" {
  for_each = var.s3_buckets

  bucket = aws_s3_bucket.buckets[each.key].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = each.value.encryption_type
      kms_master_key_id = each.value.encryption_type == "aws:kms" ? each.value.kms_key_id : null
    }
    # Ensure all objects are encrypted
    bucket_key_enabled = each.value.encryption_type == "aws:kms" ? true : false
  }
}

# Block public access to S3 buckets
# Best Practice: Block all public access by default to prevent accidental data exposure
# This is a critical security measure for customer data
resource "aws_s3_bucket_public_access_block" "buckets" {
  for_each = var.s3_buckets

  bucket = aws_s3_bucket.buckets[each.key].id

  # Block all forms of public access
  block_public_acls       = each.value.block_public_acls
  block_public_policy     = each.value.block_public_policy
  ignore_public_acls      = each.value.ignore_public_acls
  restrict_public_buckets = each.value.restrict_public_buckets
}

# Configure lifecycle rules for S3 buckets
# Best Practice: Use lifecycle policies to automatically transition objects to cheaper storage classes
# This reduces storage costs while maintaining data availability
resource "aws_s3_bucket_lifecycle_configuration" "buckets" {
  for_each = {
    for k, v in var.s3_buckets : k => v if length(v.lifecycle_rules) > 0
  }

  bucket = aws_s3_bucket.buckets[each.key].id

  dynamic "rule" {
    for_each = each.value.lifecycle_rules
    content {
      id     = rule.value.id
      status = rule.value.status

      # Filter: Apply rule to all objects (empty filter applies to entire bucket)
      # Best Practice: Use filter to specify which objects the rule applies to
      # Empty filter means the rule applies to all objects in the bucket
      filter {}

      # Expiration: Delete objects after specified days
      dynamic "expiration" {
        for_each = rule.value.expiration_days != null ? [1] : []
        content {
          days = rule.value.expiration_days
        }
      }

      # Transition: Move objects to cheaper storage class after specified days
      dynamic "transition" {
        for_each = rule.value.transition_days != null ? [1] : []
        content {
          days          = rule.value.transition_days
          storage_class = rule.value.storage_class
        }
      }
    }
  }

  # Ensure versioning is enabled before applying lifecycle rules
  depends_on = [aws_s3_bucket_versioning.buckets]
}

# Apply bucket policies for access control
# Best Practice: Use bucket policies to control access at the bucket level
# This provides fine-grained access control beyond IAM policies
resource "aws_s3_bucket_policy" "buckets" {
  for_each = {
    for k, v in var.s3_buckets : k => v if v.bucket_policy != null
  }

  bucket = aws_s3_bucket.buckets[each.key].id
  policy = each.value.bucket_policy

  # Ensure public access block is configured before applying policy
  depends_on = [aws_s3_bucket_public_access_block.buckets]
}

# ============================================================================
# EBS VOLUMES
# ============================================================================

# Create EBS volumes for persistent block storage
# Best Practice: Use EBS volumes for database storage and application data
# All volumes are encrypted by default for customer data protection
resource "aws_ebs_volume" "volumes" {
  for_each = var.ebs_volumes

  # Volume name follows pattern: {volume_name}-{environment}
  # Example: database-data-dev, application-storage-dev
  availability_zone = each.value.availability_zone
  size              = each.value.size
  type              = each.value.type
  iops              = each.value.iops
  throughput        = each.value.throughput

  # Enable encryption for all volumes
  # Best Practice: Encrypt all EBS volumes to protect customer data at rest
  # Uses AWS-managed KMS key by default, or customer-managed key if specified
  encrypted  = each.value.encrypted
  kms_key_id = each.value.kms_key_id

  # Create from snapshot if specified
  snapshot_id = each.value.snapshot_id

  # Tags for resource management and cost tracking
  tags = merge(
    var.tags,
    {
      Name        = "${each.value.name}-${var.environment}"
      Environment = var.environment
      ManagedBy   = "terraform"
      Type        = "ebs-volume"
    }
  )
}

