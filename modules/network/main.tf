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
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.this.id
}


resource "aws_subnet" "public" {
  for_each = var.public_subnets

  vpc_id                  = aws_vpc.this.id
  cidr_block              = each.value.cidr
  availability_zone       = lookup(local.az_map, each.value.az)
  map_public_ip_on_launch = true
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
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
}

/*
locals {
  nat_subnets = aws_subnet.public
}

resource "aws_eip" "nat" {
  for_each = local.nat_subnets
  vpc      = true
  tags     = { Name = "NAT-EIP-${each.key}" }
}

resource "aws_nat_gateway" "nat" {
  for_each      = aws_eip.nat
  allocation_id = each.value.id
  # Привязываем NAT Gateway к соответствующей публичной подсети по ключу
  subnet_id     = aws_subnet.public[each.key].id 
  tags          = { Name = "NAT-${each.key}" }
}

# 2. Создание приватных таблиц маршрутизации (по одной для каждой AZ/приватной подсети)
resource "aws_route_table" "private" {
  for_each = aws_subnet.private
  vpc_id   = aws_vpc.this.id
  tags     = { Name = "Private-RT-${each.key}" }

  route {
    cidr_block = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat[replace(each.key, "private", "public")].id
  }
}

resource "aws_route_table_association" "private" {
  for_each = aws_subnet.private
  
  subnet_id      = each.value.id
  route_table_id = aws_route_table.private[each.key].id
}
*/