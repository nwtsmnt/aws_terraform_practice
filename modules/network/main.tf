data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  az_map = { for n in data.aws_availability_zones.available.names : substr(n, length(n) - 1, 1) => n }
}

resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true
}

# Manage default security group: remove default ingress/egress rules and
# allow optional rules via variables using dynamic blocks.
resource "aws_default_security_group" "default" {
  vpc_id = aws_vpc.this.id
  revoke_rules_on_delete = true

  ingress {
    protocol  = "-1"
    self      = true
    from_port = 0
    to_port   = 0
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
/*
  dynamic "ingress" {
    for_each = var.default_sg_ingress
    content {
      description      = lookup(ingress.value, "description", null)
      from_port        = lookup(ingress.value, "from_port", null)
      to_port          = lookup(ingress.value, "to_port", null)
      protocol         = lookup(ingress.value, "protocol", null)
      cidr_blocks      = lookup(ingress.value, "cidr_blocks", null)
      ipv6_cidr_blocks = lookup(ingress.value, "ipv6_cidr_blocks", null)
      security_groups  = lookup(ingress.value, "security_groups", null)
      self             = lookup(ingress.value, "self", null)
    }
  }

  dynamic "egress" {
    for_each = var.default_sg_egress
    content {
      description      = lookup(egress.value, "description", null)
      from_port        = lookup(egress.value, "from_port", null)
      to_port          = lookup(egress.value, "to_port", null)
      protocol         = lookup(egress.value, "protocol", null)
      cidr_blocks      = lookup(egress.value, "cidr_blocks", null)
      ipv6_cidr_blocks = lookup(egress.value, "ipv6_cidr_blocks", null)
      security_groups  = lookup(egress.value, "security_groups", null)
      self             = lookup(egress.value, "self", null)
    }
  }
  */


resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.this.id

  tags = {
    Name = "main-igw"
    Type = "internet-gateway"
  }
}


resource "aws_subnet" "public" {
  for_each = var.public_subnets

  vpc_id                  = aws_vpc.this.id
  cidr_block              = each.value.cidr
  availability_zone       = lookup(local.az_map, each.value.az)
  map_public_ip_on_launch = true

  tags = {
    Name = "${each.key}-${lookup(local.az_map, each.value.az)}"
    Type = "public"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "public-rt"
    Type = "public-route-table"
  }
}

resource "aws_route_table_association" "public" {
  for_each = aws_subnet.public 

  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

resource "aws_subnet" "private" {
  for_each = var.private_subnets

  vpc_id            = aws_vpc.this.id
  cidr_block        = each.value.cidr
  availability_zone = lookup(local.az_map, each.value.az)

  tags = {
    Name = "${each.key}-${lookup(local.az_map, each.value.az)}"
    Type = "private"
  }
}

# NAT Gateway Configuration
# Best Practice: Create one NAT Gateway per public subnet/AZ for high availability
# This ensures private subnets can access the internet even if one AZ fails
locals {
  # Map AZ letters to public subnet keys for NAT Gateway matching
  # This allows private subnets to find their corresponding NAT Gateway by AZ
  az_to_public_subnet = {
    for key, subnet in var.public_subnets : subnet.az => key
  }
  
  # Get the first public subnet key as fallback (for cases where private subnet AZ doesn't match)
  first_public_subnet_key = keys(var.public_subnets)[0]
  
  # Map private subnet keys to their corresponding public subnet key (by AZ)
  # If no NAT Gateway exists in same AZ, use the first available NAT Gateway
  private_to_nat_mapping = {
    for priv_key, priv_subnet in var.private_subnets : priv_key => try(
      local.az_to_public_subnet[priv_subnet.az],
      local.first_public_subnet_key
    )
  }
}

# Elastic IP addresses for NAT Gateways
# Best Practice: Allocate EIPs in VPC domain to ensure they remain with the VPC
resource "aws_eip" "nat" {
  for_each = aws_subnet.public
  domain   = "vpc"

  tags = {
    Name = "nat-eip-${each.key}"
    Type = "nat-gateway-eip"
  }

  depends_on = [aws_internet_gateway.igw]
}

# NAT Gateways in public subnets
# Best Practice: Place NAT Gateway in public subnet to allow outbound internet access
# for resources in private subnets while maintaining security
resource "aws_nat_gateway" "this" {
  for_each = aws_eip.nat

  allocation_id = each.value.id
  subnet_id     = aws_subnet.public[each.key].id

  tags = {
    Name = "nat-gateway-${each.key}"
    Type = "nat-gateway"
  }

  depends_on = [aws_internet_gateway.igw]
}

# Private Route Tables
# Best Practice: Create separate route table per private subnet/AZ
# Route internet-bound traffic (0.0.0.0/0) through NAT Gateway in same AZ
resource "aws_route_table" "private" {
  for_each = aws_subnet.private
  vpc_id   = aws_vpc.this.id

  tags = {
    Name = "private-rt-${each.key}"
    Type = "private-route-table"
  }
}

# Route for private subnets to access internet via NAT Gateway
# Best Practice: Route all outbound traffic through NAT Gateway for security
# Each private subnet routes through the NAT Gateway in the same AZ
resource "aws_route" "private_nat" {
  for_each = aws_route_table.private

  route_table_id         = each.value.id
  destination_cidr_block = "0.0.0.0/0"
  # Match NAT Gateway by finding the public subnet in the same AZ
  nat_gateway_id         = aws_nat_gateway.this[local.private_to_nat_mapping[each.key]].id

  lifecycle {
    create_before_destroy = true
  }
}

# Associate private subnets with their route tables
# Best Practice: Explicit association ensures proper routing configuration
resource "aws_route_table_association" "private" {
  for_each = aws_subnet.private

  subnet_id      = each.value.id
  route_table_id = aws_route_table.private[each.key].id
}