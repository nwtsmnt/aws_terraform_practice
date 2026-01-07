# Secure Cloud Infrastructure - AWS Terraform Implementation

A comprehensive cloud infrastructure implementation on AWS using Terraform Infrastructure as Code. This project demonstrates enterprise-grade cloud architecture following AWS Well-Architected Framework principles.

## Table of Contents

- [Scenario](#scenario)
- [Architecture Overview](#architecture-overview)
- [Infrastructure Components](#infrastructure-components)
- [Project Structure](#project-structure)
- [Prerequisites](#prerequisites)
- [Getting Started](#getting-started)
- [Best Practices](#best-practices)
- [Security](#security)

## Scenario

Imagine you have been employed as a cloud solution analyst by a global company that provides digital transformation solutions and services. The company offers cloud, cybersecurity, and computing solutions as well as end-to-end vertical solutions, data platforms, and infrastructure solutions.

The company has 6 working teams, each with specific operational requirements:

1. DevOpsTeam - Infrastructure management and deployments
2. ComplianceTeam - Regulatory adherence and compliance monitoring
3. RedTeam - Security testing and penetration testing
4. D-TransformationTeam - Data processing and transformation
5. SalesTeam - Customer-facing web applications
6. AdministrativeTeam - System administration with full access

This infrastructure was designed to support all six teams with appropriate network isolation, security controls, and access permissions.

## Architecture Overview

The infrastructure implements a multi-layered security architecture with defence in depth principles:

- Network segmentation through public and private subnets
- Least privilege access via IAM roles with minimal required permissions
- High availability through multi-AZ deployment with auto-scaling
- Encryption at rest and in transit
- Defence in depth with multiple security layers

### Key Components

- VPC with public and private subnets across multiple availability zones
- Internet Gateway for public subnet connectivity
- NAT Gateway for private subnet outbound access
- Application Load Balancer for traffic distribution
- Auto Scaling Groups for automatic capacity adjustment
- IAM roles and security groups for access control
- S3 buckets with encryption and lifecycle policies
- EC2 instances for all teams

## Infrastructure Components

### Network Module
VPC with CIDR block 10.0.0.0/16, public subnets (10.0.0.0/24) for internet-facing resources, private subnets (10.0.10.0/24) for isolated resources, Internet Gateway, and NAT Gateways (one per AZ).

### IAM Module
IAM user groups for all six teams. IAM roles for EC2 instances with least-privilege permissions: D-TransformationTeam has read/write S3 access, SalesTeam has read-only S3 access, other teams have appropriate permissions.

### Security Groups Module
Team-specific security groups with strict rules. SalesTeam allows HTTP/HTTPS from internet and SSH from VPC. ComplianceTeam restricts access to VPC-only with NAT Gateway egress.

### Compute Module
EC2 instances for all teams. SalesTeam and DevOpsTeam in public subnets, ComplianceTeam, D-TransformationTeam, RedTeam, and AdministrativeTeam in private subnets. All instances require IMDSv2 and have encrypted root volumes.

### Auto Scaling Module
Launch Templates and Auto Scaling Groups with CloudWatch-based scaling policies. Integrates with Application Load Balancer for automatic instance registration.

### Load Balancer Module
Internet-facing Application Load Balancer with target groups, health checks, and HTTP listeners. Cross-zone load balancing enabled.

### Storage Module
Three S3 buckets with server-side encryption, versioning, and lifecycle policies. Customer Data transitions to Glacier after 90 days with 7-year retention. Audit Logs transition after 30 days with 10-year retention. Application Data uses Intelligent-Tiering. Encrypted EBS volumes for database and application storage.

### Logging Module
VPC Flow Logs to CloudWatch with 365-day retention.

## Project Structure

```
coursework2/
├── main.tf                 # Root module configuration
├── variables.tf            # Root-level variables
├── locals.tf              # Local values and tags
├── data.tf                # Data sources (AMI lookup)
├── providers.tf           # Provider configuration
├── main.auto.tfvars        # Default variable values
├── README.md              # This file
└── modules/
    ├── network/           # VPC, subnets, gateways, route tables
    ├── iam-groups/        # IAM user groups
    ├── security-groups/    # Security group definitions
    ├── iam-roles/         # IAM roles and instance profiles
    ├── storage/           # S3 buckets and EBS volumes
    ├── compute/           # EC2 instances
    ├── autoscaling/       # Launch templates and ASGs
    ├── loadbalancer/      # Application Load Balancer
    └── logging/           # VPC Flow Logs
```

Each module contains main.tf, variables.tf, outputs.tf, versions.tf, and README.md.

## Prerequisites

- Terraform >= 1.0
- AWS CLI configured with appropriate credentials
- AWS account with permissions to create VPC, EC2, IAM, S3, ELB resources and CloudWatch Logs
- Sufficient AWS service quotas (vCPU limits, etc.)

## Getting Started

### 1. Clone the Repository

```bash
git clone <repository-url>
cd coursework2
```

### 2. Configure Variables

Edit `main.auto.tfvars`:

```hcl
aws_region  = "eu-north-1"
domain      = "your-domain.com"
environment = "dev"
```

### 3. Initialize and Apply

```bash
terraform init
terraform plan
terraform apply
```

### 4. Destroy Resources

```bash
terraform destroy
```

## Best Practices

This implementation follows AWS and Terraform best practices:

**Security**: Least-privilege IAM policies, defence in depth, encryption at rest and in transit, network isolation, IMDSv2 requirement.

**Infrastructure as Code**: Modular, reusable Terraform modules, version control, comprehensive documentation, variable validation, proper output management.

**High Availability**: Multi-AZ deployment, auto-scaling, load balancing, application-level health checks, NAT Gateway redundancy.

**Cost Optimisation**: S3 lifecycle policies, right-sized instance types, auto-scaling, comprehensive resource tagging.

## Security

**IAM Permissions**: D-TransformationTeam has read/write S3 access for data processing. SalesTeam has read-only S3 access. ComplianceTeam has read-only access for monitoring. DevOpsTeam has EC2, CloudWatch, and S3 full access. RedTeam has limited access for security testing. AdministrativeTeam has administrator access.

**Network Security**: Public subnets host internet-facing resources only. Private subnets host isolated resources with NAT Gateway egress. Security groups enforce restrictive ingress/egress rules.

**Data Protection**: All S3 buckets use server-side encryption (SSE-S3). All EBS volumes are encrypted. S3 versioning enabled. Public access blocked on all S3 buckets.



**Note**: This infrastructure is designed for educational purposes. For production deployments, review and adjust security settings, enable deletion protection, configure HTTPS with SSL certificates, and implement additional monitoring and logging.
