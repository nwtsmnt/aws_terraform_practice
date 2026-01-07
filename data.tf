//data "aws_route53_zone" "selected" {
//  name         = var.domain
//  private_zone = false
//}

//when we want to use existing data from AWS, we can use data.tf file

# Data source to get the latest Amazon Linux 2023 AMI
# Best Practice: Use data sources to dynamically fetch AMI IDs rather than hardcoding
# This ensures instances use the latest patched AMI images for security
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}