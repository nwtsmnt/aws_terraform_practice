# Variable definitions for Storage Module
# This module creates S3 buckets and EBS volumes with encryption for customer data storage
# Following AWS best practices: encryption at rest, versioning, lifecycle policies, and access control

variable "environment" {
  type        = string
  description = "The deployment environment (e.g., dev, staging, prod)"
}

variable "s3_buckets" {
  type = map(object({
    # Bucket name (will be prefixed with environment)
    name = string
    # Description of the bucket's purpose
    description = string
    # Enable versioning for object version management
    versioning_enabled = optional(bool, true)
    # Encryption type: "AES256" (SSE-S3) or "aws:kms" (SSE-KMS)
    encryption_type = optional(string, "AES256")
    # KMS key ID for SSE-KMS (required if encryption_type is "aws:kms")
    kms_key_id = optional(string, null)
    # Enable MFA delete protection (requires MFA to delete versions)
    mfa_delete = optional(bool, false)
    # Lifecycle configuration
    lifecycle_rules = optional(list(object({
      id     = string
      status = string
      expiration_days = optional(number, null)
      transition_days = optional(number, null)
      storage_class   = optional(string, "GLACIER")
    })), [])
    # Public access block settings
    block_public_acls       = optional(bool, true)
    block_public_policy    = optional(bool, true)
    ignore_public_acls      = optional(bool, true)
    restrict_public_buckets = optional(bool, true)
    # Bucket policy (JSON string)
    bucket_policy = optional(string, null)
  }))
  description = "Map of S3 bucket configurations"
  default     = {}
}

variable "ebs_volumes" {
  type = map(object({
    # Volume name (will be prefixed with environment)
    name = string
    # Availability zone for the volume
    availability_zone = string
    # Size in GB
    size = number
    # Volume type (gp3, gp2, io1, io2, sc1, st1)
    type = optional(string, "gp3")
    # IOPS (required for io1 and io2)
    iops = optional(number, null)
    # Throughput in MB/s (for gp3)
    throughput = optional(number, null)
    # Enable encryption
    encrypted = optional(bool, true)
    # KMS key ID for encryption (uses default if not specified)
    kms_key_id = optional(string, null)
    # Snapshot ID to create volume from (optional)
    snapshot_id = optional(string, null)
  }))
  description = "Map of EBS volume configurations"
  default     = {}
}

variable "tags" {
  type        = map(string)
  description = "Common tags to apply to all storage resources"
  default     = {}
}

