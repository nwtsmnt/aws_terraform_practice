output "flow_log_id" {
	description = "ID of the created VPC Flow Log"
	value       = aws_flow_log.flow.id
}

output "cloudwatch_log_group_arn" {
	description = "ARN of the CloudWatch Log Group"
	value       = aws_cloudwatch_log_group.main_vcp_flow_logs.arn
}

output "flow_logs_role_arn" {
	description = "ARN of the IAM role used by flow logs"
	value       = aws_iam_role.flow_logs_role.arn
}

