variable "environment" {
  type        = string
  description = "The deployment environment (e.g., dev, staging, prod)"
}

variable "aws_region" {
  type        = string
  description = "The AWS region to deploy resources in"
}

variable "domain" {
  type        = string
  description = "The domain name for the deployment"
}

//this file is used to store information about variables used in the script