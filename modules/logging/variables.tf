variable "cloudwatch_log_group_name" {
  type        = string
  description = "Name of the CloudWatch Log Group for VPC Flow Logs"
}

variable "vpc_id" {
  type        = string
  description = "The ID of the VPC to enable flow logs for"
}
