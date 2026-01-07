resource "aws_cloudwatch_log_group" "main_vcp_flow_logs" {
  name = var.cloudwatch_log_group_name
  retention_in_days = 365 
}

resource "aws_iam_role" "flow_logs_role" {
  name               = "${var.cloudwatch_log_group_name}-flow-logs-role"
  assume_role_policy = data.aws_iam_policy_document.assume_role.json
}

data "aws_iam_policy_document" "policy" {
  statement {
    effect = "Allow"

    actions = [
      "logs:CreateLogGroup",
      "logs:CreateLogStream",
      "logs:PutLogEvents",
      "logs:DescribeLogGroups",
      "logs:DescribeLogStreams",
    ]

    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "flow_logs_policy" {
  name   = "${var.cloudwatch_log_group_name}-flow-logs-policy"
  role   = aws_iam_role.flow_logs_role.id
  policy = data.aws_iam_policy_document.policy.json
}

resource "aws_flow_log" "flow" {
  iam_role_arn    = aws_iam_role.flow_logs_role.arn
  log_destination = aws_cloudwatch_log_group.main_vcp_flow_logs.arn
  traffic_type    = "ALL"
  vpc_id          = var.vpc_id
}

data "aws_iam_policy_document" "assume_role" {
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["vpc-flow-logs.amazonaws.com"]
    }

    actions = ["sts:AssumeRole"]
  }
}