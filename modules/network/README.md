# Network module

Creates a VPC with public and private subnets and an Internet Gateway.

(No example files or default values are provided in the module.)

Variables:
- `vpc_cidr` - CIDR for VPC
- `public_subnets` - list of objects with `cidr` and single-letter `az` for public subnets (e.g. { cidr="10.0.0.0/24", az="a" })
- `private_subnets` - list of objects with `cidr` and single-letter `az` for private subnets
- NAT gateways are created by default (one NAT gateway per public subnet/AZ).
- **Tags:** do not need to pass `tags` to the module — tags are managed in the root provider via `default_tags`.
- **Default Security Group:** module removes default ingress/egress rules and supports adding rules via `default_sg_ingress` and `default_sg_egress` variables (lists of maps). Rules are applied with dynamic blocks.
Outputs:
- `vpc_id`, `public_subnet_ids`, `private_subnet_ids`, `public_subnet_cidrs`, `private_subnet_cidrs`, `public_subnet_azs`, `private_subnet_azs`
