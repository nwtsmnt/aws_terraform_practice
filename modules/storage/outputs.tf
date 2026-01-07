# Output definitions for Storage Module
# These outputs allow other modules to reference the created storage resources

# S3 Bucket Outputs
output "s3_bucket_ids" {
  description = "Map of bucket keys to S3 bucket IDs"
  value       = { for k, v in aws_s3_bucket.buckets : k => v.id }
}

output "s3_bucket_arns" {
  description = "Map of bucket keys to S3 bucket ARNs"
  value       = { for k, v in aws_s3_bucket.buckets : k => v.arn }
}

output "s3_bucket_domain_names" {
  description = "Map of bucket keys to S3 bucket domain names"
  value       = { for k, v in aws_s3_bucket.buckets : k => v.bucket_domain_name }
}

output "s3_buckets" {
  description = "Complete information about all created S3 buckets"
  value = {
    for k, v in aws_s3_bucket.buckets : k => {
      id                = v.id
      arn               = v.arn
      bucket_domain_name = v.bucket_domain_name
      bucket_regional_domain_name = v.bucket_regional_domain_name
      hosted_zone_id    = v.hosted_zone_id
      region            = v.region
    }
  }
}

# EBS Volume Outputs
output "ebs_volume_ids" {
  description = "Map of volume keys to EBS volume IDs"
  value       = { for k, v in aws_ebs_volume.volumes : k => v.id }
}

output "ebs_volume_arns" {
  description = "Map of volume keys to EBS volume ARNs"
  value       = { for k, v in aws_ebs_volume.volumes : k => v.arn }
}

output "ebs_volumes" {
  description = "Complete information about all created EBS volumes"
  value = {
    for k, v in aws_ebs_volume.volumes : k => {
      id               = v.id
      arn              = v.arn
      availability_zone = v.availability_zone
      size             = v.size
      type             = v.type
      encrypted        = v.encrypted
      kms_key_id       = v.kms_key_id
    }
  }
}

