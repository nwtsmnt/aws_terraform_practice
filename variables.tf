variable "environemnt" {
  type        = string
  description = "The environment for the deployment (e.g., dev, prod)"
}

variable "aws_region" {
  type        = string
  description = "The AWS region to deploy resources in"
}

variable "domain" {
  type        = string
  description = "The domain name for the deployment"
}