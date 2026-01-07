module "network" {
  source = "./modules/network"

  vpc_cidr = "10.0.0.0/16"
  public_subnets = {
    "app-public-a" = { cidr = "10.0.0.0/24", az = "a" }
  }

  private_subnets = {
    "app-private-a" = { cidr = "10.0.10.0/24", az = "b" }
  }
  /*
  default_sg_ingress = [
    { protocol = "tcp", from_port = 80, to_port = 80, cidr_blocks = ["0.0.0.0/0"], description = "Allow HTTP" },
    { protocol = "tcp", from_port = 443, to_port = 443, cidr_blocks = ["0.0.0.0/0"], description = "Allow HTTPS" }
  ]
  default_sg_egress = [
    { protocol = "-1", from_port = 0, to_port = 0, cidr_blocks = ["0.0.0.0/0"], description = "Allow all outbound" }
  ]
  */
}

module "logging" {
  source = "./modules/logging"

  cloudwatch_log_group_name = "smalr-main-vpc-flow-logs"
  vpc_id                    = module.network.vpc_id
}

# creates IAM user groups for all six teams
module "iam_groups" {
  source = "./modules/iam-groups"

  environment = var.environment

  teams = {
    devops = {
      name        = "DevOpsTeam"
      path        = "/groups/"
      description = "Group for DevOps engineers managing infrastructure and deployments"
    }

    compliance = {
      name        = "ComplianceTeam"
      path        = "/groups/"
      description = "Group for compliance officers ensuring regulatory adherence"
    }

    redteam = {
      name        = "RedTeam"
      path        = "/groups/"
      description = "Group for security testing and penetration testing specialists"
    }

    dtransformation = {
      name        = "D-TransformationTeam"
      path        = "/groups/"
      description = "Group for data engineers processing and transforming data"
    }

    sales = {
      name        = "SalesTeam"
      path        = "/groups/"
      description = "Group for sales team members with read-only access to customer data"
    }

    administrative = {
      name        = "AdministrativeTeam"
      path        = "/groups/"
      description = "Group for system administrators with full access privileges"
    }
  }

  enable_mfa_enforcement = false
  tags                    = local.tags
}

# creates security groups for each team with ingress and egress rules
module "security_groups" {
  source = "./modules/security-groups"

  vpc_id      = module.network.vpc_id
  vpc_cidr    = "10.0.0.0/16"
  environment = var.environment

  security_groups = {
    # sales team: allows HTTP/HTTPS from internet, SSH from VPC
    sales = {
      name        = "SalesTeam"
      description = "Security group for Sales team - public-facing with HTTP/HTTPS access"
      ingress = [
        {
          description = "allow HTTP from internet"
          from_port   = 80
          to_port     = 80
          protocol    = "tcp"
          cidr_blocks = ["0.0.0.0/0"]
        },
        {
          description = "allow HTTPS from internet"
          from_port   = 443
          to_port     = 443
          protocol    = "tcp"
          cidr_blocks = ["0.0.0.0/0"]
        },
        {
          description = "allow SSH from VPC"
          from_port   = 22
          to_port     = 22
          protocol    = "tcp"
          cidr_blocks = ["10.0.0.0/16"]
        }
      ]
      egress = [
        {
          description = "allow all outbound traffic"
          from_port   = 0
          to_port     = 0
          protocol    = "-1"
          cidr_blocks = ["0.0.0.0/0"]
        }
      ]
    }

    # compliance team: VPC-only access with NAT gateway egress
    compliance = {
      name        = "ComplianceTeam"
      description = "Security group for Compliance team - isolated with restricted access"
      ingress = [
        {
          description = "allow SSH from VPC"
          from_port   = 22
          to_port     = 22
          protocol    = "tcp"
          cidr_blocks = ["10.0.0.0/16"]
        },
        {
          description = "allow HTTPS from VPC"
          from_port   = 443
          to_port     = 443
          protocol    = "tcp"
          cidr_blocks = ["10.0.0.0/16"]
        },
        {
          description = "allow internal communication within security group"
          from_port   = 0
          to_port     = 65535
          protocol    = "tcp"
          self        = true
        }
      ]
      egress = [
        {
          description = "allow HTTPS outbound via NAT gateway"
          from_port   = 443
          to_port     = 443
          protocol    = "tcp"
          cidr_blocks = ["0.0.0.0/0"]
        },
        {
          description = "allow HTTP outbound via NAT gateway"
          from_port   = 80
          to_port     = 80
          protocol    = "tcp"
          cidr_blocks = ["0.0.0.0/0"]
        },
        {
          description = "allow DNS queries"
          from_port   = 53
          to_port     = 53
          protocol    = "udp"
          cidr_blocks = ["0.0.0.0/0"]
        }
      ]
    }

    # data transformation team: access to data processing services
    dtransformation = {
      name        = "D-TransformationTeam"
      description = "Security group for Data Transformation team - data processing access"
      ingress = [
        {
          description = "Allow SSH access from VPC for management"
          from_port   = 22
          to_port     = 22
          protocol    = "tcp"
          cidr_blocks = ["10.0.0.0/16"]
        },
        {
          description = "Allow internal communication within same security group"
          from_port   = 0
          to_port     = 65535
          protocol    = "tcp"
          self        = true
        }
      ]
      egress = [
        {
          description = "Allow HTTPS outbound for S3 and AWS services"
          from_port   = 443
          to_port     = 443
          protocol    = "tcp"
          cidr_blocks = ["0.0.0.0/0"]
        },
        {
          description = "Allow HTTP outbound for S3 and AWS services"
          from_port   = 80
          to_port     = 80
          protocol    = "tcp"
          cidr_blocks = ["0.0.0.0/0"]
        },
        {
          description = "Allow MySQL/Aurora database access (port 3306)"
          from_port   = 3306
          to_port     = 3306
          protocol    = "tcp"
          cidr_blocks = ["10.0.0.0/16"]
        },
        {
          description = "Allow PostgreSQL database access (port 5432)"
          from_port   = 5432
          to_port     = 5432
          protocol    = "tcp"
          cidr_blocks = ["10.0.0.0/16"]
        },
        {
          description = "Allow DNS queries"
          from_port   = 53
          to_port     = 53
          protocol    = "udp"
          cidr_blocks = ["0.0.0.0/0"]
        }
      ]
    }

    # DevOps Team Security Group
    # Team requiring deployment and management access
    devops = {
      name        = "DevOpsTeam"
      description = "Security group for DevOps team - deployment and management access"
      ingress = [
        {
          description = "allow SSH from VPC"
          from_port   = 22
          to_port     = 22
          protocol    = "tcp"
          cidr_blocks = ["10.0.0.0/16"]
        },
        {
          description = "allow HTTPS from VPC"
          from_port   = 443
          to_port     = 443
          protocol    = "tcp"
          cidr_blocks = ["10.0.0.0/16"]
        },
        {
          description = "allow internal communication within security group"
          from_port   = 0
          to_port     = 65535
          protocol    = "tcp"
          self        = true
        }
      ]
      egress = [
        {
          description = "allow all outbound traffic"
          from_port   = 0
          to_port     = 0
          protocol    = "-1"
          cidr_blocks = ["0.0.0.0/0"]
        }
      ]
    }

    # red team: limited access for security testing
    redteam = {
      name        = "RedTeam"
      description = "Security group for Red Team - security testing with limited access"
      ingress = [
        {
          description = "allow SSH from VPC"
          from_port   = 22
          to_port     = 22
          protocol    = "tcp"
          cidr_blocks = ["10.0.0.0/16"]
        },
        {
          description = "allow internal communication within security group"
          from_port   = 0
          to_port     = 65535
          protocol    = "tcp"
          self        = true
        }
      ]
      egress = [
        {
          description = "allow HTTPS outbound"
          from_port   = 443
          to_port     = 443
          protocol    = "tcp"
          cidr_blocks = ["0.0.0.0/0"]
        },
        {
          description = "allow HTTP outbound"
          from_port   = 80
          to_port     = 80
          protocol    = "tcp"
          cidr_blocks = ["0.0.0.0/0"]
        },
        {
          description = "allow DNS queries"
          from_port   = 53
          to_port     = 53
          protocol    = "udp"
          cidr_blocks = ["0.0.0.0/0"]
        }
      ]
    }

    # administrative team: full management access
    administrative = {
      name        = "AdministrativeTeam"
      description = "Security group for Administrative team - full management access"
      ingress = [
        {
          description = "allow SSH from VPC"
          from_port   = 22
          to_port     = 22
          protocol    = "tcp"
          cidr_blocks = ["10.0.0.0/16"]
        },
        {
          description = "allow RDP from VPC"
          from_port   = 3389
          to_port     = 3389
          protocol    = "tcp"
          cidr_blocks = ["10.0.0.0/16"]
        },
        {
          description = "allow HTTPS from VPC"
          from_port   = 443
          to_port     = 443
          protocol    = "tcp"
          cidr_blocks = ["10.0.0.0/16"]
        },
        {
          description = "allow internal communication within security group"
          from_port   = 0
          to_port     = 65535
          protocol    = "tcp"
          self        = true
        }
      ]
      egress = [
        {
          description = "allow all outbound traffic"
          from_port   = 0
          to_port     = 0
          protocol    = "-1"
          cidr_blocks = ["0.0.0.0/0"]
        }
      ]
    }

    # load balancer: allows HTTP/HTTPS from internet, forwards to targets
    loadbalancer = {
      name        = "LoadBalancer"
      description = "Security group for Application Load Balancer - allows HTTP/HTTPS from internet"
      ingress = [
        {
          description = "allow HTTP from internet"
          from_port   = 80
          to_port     = 80
          protocol    = "tcp"
          cidr_blocks = ["0.0.0.0/0"]
        },
        {
          description = "allow HTTPS from internet"
          from_port   = 443
          to_port     = 443
          protocol    = "tcp"
          cidr_blocks = ["0.0.0.0/0"]
        }
      ]
      egress = [
        {
          description = "allow all outbound to forward to targets"
          from_port   = 0
          to_port     = 0
          protocol    = "-1"
          cidr_blocks = ["0.0.0.0/0"]
        }
      ]
    }
  }

  # Apply common tags from locals
  tags = local.tags
}

# creates IAM roles for EC2 instances with least-privilege permissions
module "iam_roles" {
  source = "./modules/iam-roles"

  environment = var.environment

  roles = {
    # data transformation team: read/write S3 and DynamoDB access
    dtransformation = {
      name              = "D-TransformationTeam"
      description       = "IAM role for Data Transformation team with read/write permissions for S3 and data services"
      service_principal = "ec2.amazonaws.com"
      path              = "/"
      inline_policies   = {
        "DataTransformationPolicy" = {
          name = "DataTransformationReadWritePolicy"
          policy = jsonencode({
            Version = "2012-10-17"
            Statement = [
              {
                Effect = "Allow"
                Action = [
                  "s3:GetObject",
                  "s3:PutObject",
                  "s3:DeleteObject",
                  "s3:ListBucket"
                ]
                Resource = [
                  "arn:aws:s3:::smalr-customer-data-2026-*",
                  "arn:aws:s3:::smalr-customer-data-2026-*/*",
                  "arn:aws:s3:::smalr-application-data-2026-*",
                  "arn:aws:s3:::smalr-application-data-2026-*/*"
                ]
              },
              {
                Effect = "Allow"
                Action = [
                  "dynamodb:GetItem",
                  "dynamodb:PutItem",
                  "dynamodb:UpdateItem",
                  "dynamodb:DeleteItem",
                  "dynamodb:Query",
                  "dynamodb:Scan"
                ]
                Resource = "arn:aws:dynamodb:*:*:table/data-*"
              },
              {
                Effect = "Allow"
                Action = [
                  "logs:CreateLogGroup",
                  "logs:CreateLogStream",
                  "logs:PutLogEvents"
                ]
                Resource = "arn:aws:logs:*:*:*"
              }
            ]
          })
        }
      }
    }

    # sales team: read-only S3 access
    sales = {
      name              = "SalesTeam"
      description       = "IAM role for Sales team with read-only permissions for customer data"
      service_principal = "ec2.amazonaws.com"
      path              = "/"
      inline_policies   = {
        "SalesReadOnlyPolicy" = {
          name = "SalesReadOnlyPolicy"
          policy = jsonencode({
            Version = "2012-10-17"
            Statement = [
              {
                Effect = "Allow"
                Action = [
                  "s3:GetObject",
                  "s3:ListBucket"
                ]
                Resource = [
                  "arn:aws:s3:::smalr-customer-data-2026-*",
                  "arn:aws:s3:::smalr-customer-data-2026-*/*"
                ]
              },
              {
                Effect = "Allow"
                Action = [
                  "cloudwatch:GetMetricStatistics",
                  "cloudwatch:ListMetrics",
                  "cloudwatch:DescribeAlarms"
                ]
                Resource = "*"
              },
              {
                Effect = "Allow"
                Action = [
                  "logs:DescribeLogGroups",
                  "logs:DescribeLogStreams",
                  "logs:GetLogEvents"
                ]
                Resource = "arn:aws:logs:*:*:*"
              }
            ]
          })
        }
      }
    }

    # compliance team: read-only access to audit logs
    compliance = {
      name              = "ComplianceTeam"
      description       = "IAM role for Compliance team with read-only access to audit logs and compliance data"
      service_principal = "ec2.amazonaws.com"
      path              = "/"
      inline_policies = {
        "ComplianceAuditPolicy" = {
          name = "ComplianceAuditReadOnlyPolicy"
          policy = jsonencode({
            Version = "2012-10-17"
            Statement = [
              {
                Effect = "Allow"
                Action = [
                  "s3:GetObject",
                  "s3:ListBucket"
                ]
                Resource = [
                  "arn:aws:s3:::smalr-audit-logs-2026-*",
                  "arn:aws:s3:::smalr-audit-logs-2026-*/*"
                ]
              },
              {
                Effect = "Allow"
                Action = [
                  "cloudtrail:LookupEvents",
                  "cloudtrail:GetTrail",
                  "cloudtrail:DescribeTrails"
                ]
                Resource = "*"
              },
              {
                Effect = "Allow"
                Action = [
                  "config:Get*",
                  "config:Describe*",
                  "config:List*"
                ]
                Resource = "*"
              },
              {
                Effect = "Allow"
                Action = [
                  "logs:DescribeLogGroups",
                  "logs:DescribeLogStreams",
                  "logs:GetLogEvents"
                ]
                Resource = "arn:aws:logs:*:*:*"
              }
            ]
          })
        }
      }
    }

    # devops team: full EC2, S3, CloudWatch access for deployments
    devops = {
      name              = "DevOpsTeam"
      description       = "IAM role for DevOps team with deployment and management permissions"
      service_principal = "ec2.amazonaws.com"
      path              = "/"
      managed_policy_arns = [
        "arn:aws:iam::aws:policy/AmazonEC2FullAccess",
        "arn:aws:iam::aws:policy/AmazonS3FullAccess",
        "arn:aws:iam::aws:policy/CloudWatchFullAccess"
      ]
      inline_policies = {
        "DevOpsDeploymentPolicy" = {
          name = "DevOpsDeploymentPolicy"
          policy = jsonencode({
            Version = "2012-10-17"
            Statement = [
              {
                Effect = "Allow"
                Action = [
                  "ecs:*",
                  "ecr:*",
                  "codebuild:*",
                  "codedeploy:*"
                ]
                Resource = "*"
              },
              {
                Effect = "Allow"
                Action = [
                  "iam:PassRole"
                ]
                Resource = "arn:aws:iam::*:role/*"
                Condition = {
                  StringEquals = {
                    "iam:PassedToService" = [
                      "ec2.amazonaws.com",
                      "ecs-tasks.amazonaws.com"
                    ]
                  }
                }
              }
            ]
          })
        }
      }
    }

    # red team: limited access for security testing
    redteam = {
      name              = "RedTeam"
      description       = "IAM role for Red Team with limited access for security testing"
      service_principal = "ec2.amazonaws.com"
      path              = "/"
      inline_policies = {
        "RedTeamTestingPolicy" = {
          name = "RedTeamTestingPolicy"
          policy = jsonencode({
            Version = "2012-10-17"
            Statement = [
              {
                Effect = "Allow"
                Action = [
                  "ec2:Describe*",
                  "ec2:GetConsoleOutput"
                ]
                Resource = "*"
              },
              {
                Effect = "Allow"
                Action = [
                  "cloudwatch:GetMetricStatistics",
                  "cloudwatch:ListMetrics"
                ]
                Resource = "*"
              },
              {
                Effect = "Allow"
                Action = [
                  "logs:DescribeLogGroups",
                  "logs:DescribeLogStreams"
                ]
                Resource = "arn:aws:logs:*:*:*"
              }
            ]
          })
        }
      }
    }

    # administrative team: full administrator access
    administrative = {
      name              = "AdministrativeTeam"
      description       = "IAM role for Administrative team with full access privileges"
      service_principal = "ec2.amazonaws.com"
      path              = "/"
      managed_policy_arns = [
        "arn:aws:iam::aws:policy/AdministratorAccess"
      ]
    }
  }

  tags = local.tags
}

# creates S3 buckets and EBS volumes with encryption
module "storage" {
  source = "./modules/storage"

  environment = var.environment

  s3_buckets = {
    # customer data: transitions to Glacier after 90 days, 7-year retention
    customer_data = {
      name                  = "smalr-customer-data-2026"
      description           = "S3 bucket for storing customer information with encryption"
      versioning_enabled    = true
      encryption_type       = "AES256"
      mfa_delete            = false
      block_public_acls     = true
      block_public_policy   = true
      ignore_public_acls    = true
      restrict_public_buckets = true
      lifecycle_rules       = [
        {
          id            = "transition-to-glacier"
          status        = "Enabled"
          transition_days = 90
          storage_class = "GLACIER"
        },
        {
          id            = "delete-old-versions"
          status        = "Enabled"
          expiration_days = 2555 # 7 years
        }
      ]
    }

    # audit logs: transitions to Glacier after 30 days, 10-year retention
    audit_logs = {
      name             = "smalr-audit-logs-2026"
      description      = "S3 bucket for storing audit logs and compliance data"
      versioning_enabled = true
      encryption_type  = "AES256" # SSE-S3 encryption
      mfa_delete       = false
      block_public_acls       = true
      block_public_policy     = true
      ignore_public_acls      = true
      restrict_public_buckets = true
      # Lifecycle rule: Transition to Glacier after 30 days, retain for 10 years
      lifecycle_rules = [
        {
          id            = "transition-to-glacier"
          status        = "Enabled"
          transition_days = 30
          storage_class = "GLACIER"
        },
        {
          id            = "retain-audit-logs"
          status        = "Enabled"
          expiration_days = 3650 # 10 years for compliance
        }
      ]
    }

    # application data: uses Intelligent-Tiering after 30 days
    application_data = {
      name             = "smalr-application-data-2026"
      description      = "S3 bucket for storing application data with read/write access"
      versioning_enabled = true
      encryption_type  = "AES256" # SSE-S3 encryption
      mfa_delete       = false
      block_public_acls       = true
      block_public_policy     = true
      ignore_public_acls      = true
      restrict_public_buckets = true
      # Lifecycle rule: Transition to Intelligent-Tiering after 30 days
      lifecycle_rules = [
        {
          id            = "transition-to-intelligent-tiering"
          status        = "Enabled"
          transition_days = 30
          storage_class = "INTELLIGENT_TIERING"
        }
      ]
    }
  }

  # EBS volumes for persistent storage (not attached to instances here)
  ebs_volumes = {
    database_storage = {
      name             = "database-storage"
      availability_zone = "eu-north-1a"
      size             = 100
      type             = "gp3"
      encrypted        = true
    }

    application_storage = {
      name             = "application-storage"
      availability_zone = "eu-north-1a"
      size             = 50
      type             = "gp3"
      encrypted        = true
    }
  }

  tags = local.tags
}

# creates EC2 instances for all teams
module "compute" {
  source = "./modules/compute"

  environment = var.environment

  instances = {
    # sales team: public subnet with internet access
    sales = {
      name                 = "SalesTeam"
      description          = "EC2 instance for Sales team in public subnet with internet access"
      ami_id               = data.aws_ami.amazon_linux.id
      instance_type        = "t3.micro"
      subnet_id            = module.network.public_subnet_ids[0]
      security_group_id    = module.security_groups.security_group_ids["sales"]
      iam_instance_profile = module.iam_roles.instance_profile_names["sales"]
      associate_public_ip  = true
      monitoring           = false
      user_data            = null
      key_name             = null
      metadata_options = {
        http_endpoint               = "enabled"
        http_tokens                 = "required"
        http_put_response_hop_limit = 1
        instance_metadata_tags      = "disabled"
      }
      root_block_device = {
        volume_type           = "gp3"
        volume_size           = 30
        encrypted             = true
        delete_on_termination = true
      }
    }

    # compliance team: private subnet with NAT gateway access
    compliance = {
      name                 = "ComplianceTeam"
      description          = "EC2 instance for Compliance team in private subnet with NAT Gateway access"
      ami_id               = data.aws_ami.amazon_linux.id
      instance_type        = "t3.micro"
      subnet_id            = module.network.private_subnet_ids[0]
      security_group_id    = module.security_groups.security_group_ids["compliance"]
      iam_instance_profile = module.iam_roles.instance_profile_names["compliance"]
      associate_public_ip  = false
      monitoring           = false
      user_data            = null
      key_name             = null
      metadata_options = {
        http_endpoint               = "enabled"
        http_tokens                 = "required"
        http_put_response_hop_limit = 1
        instance_metadata_tags      = "disabled"
      }
      root_block_device = {
        volume_type           = "gp3"
        volume_size           = 30
        encrypted             = true
        delete_on_termination = true
      }
    }

    # data transformation team: private subnet with data processing
    dtransformation = {
      name                 = "D-TransformationTeam"
      description          = "EC2 instance for Data Transformation team with read/write permissions"
      ami_id               = data.aws_ami.amazon_linux.id
      instance_type        = "t3.micro"
      subnet_id            = module.network.private_subnet_ids[0]
      security_group_id    = module.security_groups.security_group_ids["dtransformation"]
      iam_instance_profile = module.iam_roles.instance_profile_names["dtransformation"]
      associate_public_ip  = false
      monitoring           = false
      user_data            = null
      key_name             = null
      metadata_options = {
        http_endpoint               = "enabled"
        http_tokens                 = "required"
        http_put_response_hop_limit = 1
        instance_metadata_tags      = "disabled"
      }
      root_block_device = {
        volume_type           = "gp3"
        volume_size           = 30
        encrypted             = true
        delete_on_termination = true
      }
    }

    # devops team: commented out due to vCPU limit
    /*
    devops = {
      name                 = "DevOpsTeam"
      description          = "EC2 instance for DevOps team with deployment and management access"
      ami_id               = data.aws_ami.amazon_linux.id
      instance_type        = "t3.micro"
      subnet_id            = module.network.public_subnet_ids[0]
      security_group_id    = module.security_groups.security_group_ids["devops"]
      iam_instance_profile = module.iam_roles.instance_profile_names["devops"]
      associate_public_ip  = true
      monitoring           = false
      user_data            = null
      key_name             = null
      metadata_options = {
        http_endpoint               = "enabled"
        http_tokens                 = "required"
        http_put_response_hop_limit = 1
        instance_metadata_tags      = "disabled"
      }
      root_block_device = {
        volume_type           = "gp3"
        volume_size           = 30 # Minimum 30GB required by AMI snapshot
        encrypted             = true
        delete_on_termination = true
      }
    }
    */

    # red team: commented out due to vCPU limit
    /*
    redteam = {
      name                 = "RedTeam"
      description          = "EC2 instance for Red Team with limited access for security testing"
      ami_id               = data.aws_ami.amazon_linux.id
      instance_type        = "t3.micro"
      subnet_id            = module.network.private_subnet_ids[0]
      security_group_id    = module.security_groups.security_group_ids["redteam"]
      iam_instance_profile = module.iam_roles.instance_profile_names["redteam"]
      associate_public_ip  = false
      monitoring           = false
      user_data            = null
      key_name             = null
      metadata_options = {
        http_endpoint               = "enabled"
        http_tokens                 = "required"
        http_put_response_hop_limit = 1
        instance_metadata_tags      = "disabled"
      }
      root_block_device = {
        volume_type           = "gp3"
        volume_size           = 30 # Minimum 30GB required by AMI snapshot
        encrypted             = true
        delete_on_termination = true
      }
    }
    */

    # administrative team: private subnet with full access
    administrative = {
      name                 = "AdministrativeTeam"
      description          = "EC2 instance for Administrative team with full access privileges"
      ami_id               = data.aws_ami.amazon_linux.id
      instance_type        = "t3.micro"
      subnet_id            = module.network.private_subnet_ids[0]
      security_group_id    = module.security_groups.security_group_ids["administrative"]
      iam_instance_profile = module.iam_roles.instance_profile_names["administrative"]
      associate_public_ip  = false
      monitoring           = true
      user_data            = null
      key_name             = null
      metadata_options = {
        http_endpoint               = "enabled"
        http_tokens                 = "required"
        http_put_response_hop_limit = 1
        instance_metadata_tags      = "disabled"
      }
      root_block_device = {
        volume_type           = "gp3"
        volume_size           = 30
        encrypted             = true
        delete_on_termination = true
      }
    }
  }

  tags = local.tags
}

# creates launch templates and auto scaling groups with scaling policies
module "autoscaling" {
  source = "./modules/autoscaling"

  environment = var.environment

  autoscaling_groups = {
    # sales team ASG: scales based on CPU utilisation
    sales = {
      name        = "SalesTeam-ASG"
      description = "Auto Scaling Group for Sales team instances with load-based scaling"
      launch_template = {
        ami_id                = data.aws_ami.amazon_linux.id
        instance_type         = "t3.micro"
        security_group_id     = module.security_groups.security_group_ids["sales"]
        iam_instance_profile  = module.iam_roles.instance_profile_names["sales"]
        associate_public_ip   = true # Public subnet requires public IP
        user_data             = null
        key_name              = null
        root_block_device = {
          volume_type = "gp3"
          volume_size = 30 # Minimum 30GB required by AMI snapshot
          encrypted   = true
        }
      }
      asg_config = {
        min_size                  = 1
        max_size                  = 2
        desired_capacity          = 1
        subnet_ids                = module.network.public_subnet_ids
        health_check_type         = "ELB"
        health_check_grace_period = 300
        target_group_arns         = [module.loadbalancer.target_group_arns["sales-web"]]
        wait_for_capacity_timeout = "10m"
      }
      scaling_policies = {
        # scale out when CPU > 70% for 4 minutes
        scale_out = {
          adjustment        = 1
          cooldown          = 300
          cpu_threshold     = 70
          evaluation_periods = 2
          period            = 120
        }
        # scale in when CPU < 30% for 4 minutes
        scale_in = {
          adjustment        = -1
          cooldown          = 300
          cpu_threshold     = 30
          evaluation_periods = 2
          period            = 120
        }
      }
    }
  }

  tags = local.tags
}

# creates application load balancer with target groups and listeners
module "loadbalancer" {
  source = "./modules/loadbalancer"

  environment = var.environment
  vpc_id      = module.network.vpc_id

  load_balancers = {
    # sales team ALB: distributes traffic across instances
    sales = {
      name                  = "SalesTeam-ALB"
      description           = "Application Load Balancer for Sales team - distributes customer traffic"
      internal              = false
      subnet_ids            = module.network.public_subnet_ids
      security_group_id     = module.security_groups.security_group_ids["loadbalancer"]
      enable_deletion_protection = false
      enable_access_logs    = false

      target_groups = {
        web = {
          name     = "SalesTeam-Web"
          port     = 80
          protocol = "HTTP"
          health_check = {
            enabled             = true
            healthy_threshold   = 2
            unhealthy_threshold = 2
            timeout             = 5
            interval            = 30
            path                = "/"
            protocol            = "HTTP"
            matcher             = "200"
          }
          target_type          = "instance"
          deregistration_delay = 300
          stickiness = {
            enabled        = false
            type           = "lb_cookie"
            cookie_duration = 86400
          }
        }
      }

      listeners = {
        # HTTP listener forwards to target group
        http = {
          name                = "HTTP"
          port                = 80
          protocol            = "HTTP"
          default_action_type = "forward"
          target_group_key   = "web"
        }
      }
    }
  }

  tags = local.tags
}
