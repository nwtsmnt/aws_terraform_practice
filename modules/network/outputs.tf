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

output "nat_gateway_ids" {
  description = "IDs of NAT Gateways created (one per public subnet)"
  value       = { for k, v in aws_nat_gateway.this : k => v.id }
}

output "nat_eip_allocation_ids" {
  description = "EIP allocation IDs for NAT Gateways"
  value       = { for k, v in aws_eip.nat : k => v.id }
}

output "nat_eip_public_ips" {
  description = "Public IP addresses of NAT Gateway EIPs"
  value       = { for k, v in aws_eip.nat : k => v.public_ip }
}

output "internet_gateway_id" {
  description = "ID of the Internet Gateway"
  value       = aws_internet_gateway.igw.id
}

output "public_route_table_id" {
  description = "ID of the public route table"
  value       = aws_route_table.public.id
}

output "private_route_table_ids" {
  description = "IDs of private route tables (one per private subnet)"
  value       = { for k, v in aws_route_table.private : k => v.id }
}