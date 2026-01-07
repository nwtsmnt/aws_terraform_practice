# Storage Module

This module creates S3 buckets and EBS volumes with encryption for customer data storage, following AWS and Terraform best practices for data protection.

## Overview

This module implements the following best practices:
- **Encryption at Rest**: All data encrypted using SSE-S3 (AES256) or SSE-KMS
- **Versioning**: Enabled for S3 buckets to protect against accidental deletion
- **Lifecycle Policies**: Automate data lifecycle management and cost optimisation
- **Public Access Blocking**: Prevent accidental public exposure of customer data
- **Proper Tagging**: All resources tagged for management and cost tracking

## Usage

```hcl
module "storage" {
  source = "./modules/storage"

  environment = "dev"

  s3_buckets = {
    customer_data = {
      name             = "customer-data"
      description      = "S3 bucket for customer information"
      versioning_enabled = true
      encryption_type  = "AES256"
      lifecycle_rules = [
        {
          id            = "transition-to-glacier"
          status        = "Enabled"
          transition_days = 90
          storage_class = "GLACIER"
        }
      ]
    }
  }

  ebs_volumes = {
    database_storage = {
      name             = "database-storage"
      availability_zone = "eu-north-1a"
      size             = 100
      type             = "gp3"
      encrypted        = true
    }
  }

  tags = local.tags
}
```

## Inputs

| Name | Type | Description | Default | Required |
|------|------|-------------|---------|----------|
| `environment` | `string` | The deployment environment (e.g., dev, staging, prod) | - | yes |
| `s3_buckets` | `map(object)` | Map of S3 bucket configurations | `{}` | no |
| `ebs_volumes` | `map(object)` | Map of EBS volume configurations | `{}` | no |
| `tags` | `map(string)` | Common tags to apply to all storage resources | `{}` | no |

### S3 Bucket Object Structure

Each S3 bucket in the `s3_buckets` map should have the following structure:

```hcl
{
  name                = string           # Bucket name (e.g., "customer-data")
  description         = string           # Description of bucket purpose
  versioning_enabled  = optional(bool)   # Enable versioning (default: true)
  encryption_type     = optional(string) # "AES256" or "aws:kms" (default: "AES256")
  kms_key_id          = optional(string) # KMS key ID for SSE-KMS
  mfa_delete          = optional(bool)   # Enable MFA delete (default: false)
  block_public_acls   = optional(bool)   # Block public ACLs (default: true)
  lifecycle_rules     = optional(list)   # Lifecycle configuration rules
  bucket_policy       = optional(string) # Bucket policy JSON
}
```

### EBS Volume Object Structure

Each EBS volume in the `ebs_volumes` map should have the following structure:

```hcl
{
  name             = string           # Volume name (e.g., "database-storage")
  availability_zone = string          # AZ for volume placement
  size             = number           # Size in GB
  type             = optional(string)  # Volume type (default: "gp3")
  iops             = optional(number) # IOPS (for io1/io2)
  throughput       = optional(number) # Throughput in MB/s (for gp3)
  encrypted        = optional(bool)   # Enable encryption (default: true)
  kms_key_id       = optional(string) # KMS key ID (uses default if not specified)
}
```

## Outputs

| Name | Description |
|------|-------------|
| `s3_bucket_ids` | Map of bucket keys to S3 bucket IDs |
| `s3_bucket_arns` | Map of bucket keys to S3 bucket ARNs |
| `s3_bucket_domain_names` | Map of bucket keys to S3 bucket domain names |
| `s3_buckets` | Complete information about all created S3 buckets |
| `ebs_volume_ids` | Map of volume keys to EBS volume IDs |
| `ebs_volume_arns` | Map of volume keys to EBS volume ARNs |
| `ebs_volumes` | Complete information about all created EBS volumes |

## Example Output

```hcl
s3_bucket_arns = {
  customer_data = "arn:aws:s3:::customer-data-dev"
  audit_logs    = "arn:aws:s3:::audit-logs-dev"
}

ebs_volume_ids = {
  database_storage = "vol-0123456789abcdef0"
  application_storage = "vol-0987654321fedcba0"
}
```

## Best Practices Implemented

1. **Encryption at Rest**: All S3 buckets and EBS volumes encrypted by default
2. **Versioning**: S3 versioning enabled to protect against accidental deletion
3. **Lifecycle Policies**: Automatic transition to cheaper storage classes
4. **Public Access Blocking**: All public access blocked by default
5. **MFA Delete**: Optional MFA delete protection for S3 buckets
6. **Descriptive Naming**: Consistent naming pattern with environment
7. **Proper Tagging**: All resources tagged for management
8. **Modular Design**: Reusable across environments

## Encryption Options

### S3 Encryption
- **SSE-S3 (AES256)**: AWS-managed encryption keys (simpler, no additional cost)
- **SSE-KMS**: Customer-managed encryption keys (more control, audit trail)

### EBS Encryption
- **Default Encryption**: Uses AWS-managed KMS key
- **Custom KMS Key**: Specify `kms_key_id` for customer-managed keys

## Lifecycle Policies

Lifecycle policies automatically manage object storage classes:
- **Transition Rules**: Move objects to cheaper storage classes (e.g., GLACIER, INTELLIGENT_TIERING)
- **Expiration Rules**: Automatically delete objects after specified days

Example lifecycle rule:
```hcl
{
  id            = "transition-to-glacier"
  status        = "Enabled"
  transition_days = 90
  storage_class = "GLACIER"
}
```

## Storage Classes

| Class | Use Case | Cost | Access Time |
|-------|----------|------|-------------|
| STANDARD | Frequently accessed data | Highest | Immediate |
| INTELLIGENT_TIERING | Unknown access patterns | Variable | Immediate |
| STANDARD_IA | Infrequently accessed | Lower | Immediate |
| GLACIER | Archive data | Lowest | 1-5 minutes |
| DEEP_ARCHIVE | Long-term archive | Lowest | 12 hours |

## Notes

- S3 bucket names must be globally unique across all AWS accounts
- EBS volumes must be in the same AZ as the EC2 instance they attach to
- Lifecycle policies require versioning to be enabled
- MFA delete requires MFA to be enabled on your AWS account
- Public access blocking is a critical security measure for customer data
- Encryption cannot be disabled after enabling on EBS volumes

## Related Resources

After creating storage resources, you may want to:
- Attach EBS volumes to EC2 instances
- Configure bucket policies for team access
- Set up CloudTrail for S3 bucket access logging
- Monitor storage costs with AWS Cost Explorer

