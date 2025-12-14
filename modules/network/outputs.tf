output "vpc_id" {
  description = "The ID of the VPC"
  value       = aws_vpc.this.id
}

output "public_subnet_ids" {
  description = "IDs of public subnets"
  value       = [for s in aws_subnet.public : s.id]
}

output "private_subnet_ids" {
  description = "IDs of private subnets"
  value       = [for s in aws_subnet.private : s.id]
}

output "public_subnet_cidrs" {
  description = "CIDRs of public subnets"
  value       = [for s in aws_subnet.public : s.cidr_block]
}

output "private_subnet_cidrs" {
  description = "CIDRs of private subnets"
  value       = [for s in aws_subnet.private : s.cidr_block]
}

output "public_subnet_azs" {
  description = "Availability zones of public subnets"
  value       = [for s in aws_subnet.public : s.availability_zone]
}

output "private_subnet_azs" {
  description = "Availability zones of private subnets"
  value       = [for s in aws_subnet.private : s.availability_zone]
}

/*
output "nat_gateway_ids" {
  description = "IDs of NAT Gateways created (one per public subnet)"
  value       = aws_nat_gateway.nat[*].id
}

output "nat_eip_allocation_ids" {
  description = "EIP allocation IDs for NAT Gateways"
  value       = aws_eip.nat[*].id
}
*/