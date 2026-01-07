variable "vpc_cidr" {
  type        = string
  description = "CIDR block for the VPC"
}

variable "public_subnets" {
  type = map(object({
    cidr = string
    az   = string
  }))
  description = "List of objects with CIDR and AZ letter for public subnets (az: single letter, e.g. 'a')."
  validation {
    condition     = alltrue([for s in var.public_subnets : length(s.az) == 1 && can(regex("^[a-z]$", s.az))])
    error_message = "Each public_subnet.az must be a single lowercase letter (e.g., 'a')."
  }
}

variable "private_subnets" {
  type = map(object({
    cidr = string
    az   = string
  }))
  description = "List of objects with CIDR and AZ letter for private subnets (az: single letter, e.g. 'a')."
  validation {
    condition     = alltrue([for s in var.private_subnets : length(s.az) == 1 && can(regex("^[a-z]$", s.az))])
    error_message = "Each private_subnet.az must be a single lowercase letter (e.g., 'a')."
  }
}

variable "default_sg_ingress" {
  type = list(object({
    protocol         = string
    from_port        = number
    to_port          = number
    cidr_blocks      = optional(list(string))
    ipv6_cidr_blocks = optional(list(string))
    security_groups  = optional(list(string))
    self             = optional(bool)
    description      = optional(string)
  }))
  description = "List of ingress rule objects for the default security group"
  default     = []
}

variable "default_sg_egress" {
  type = list(object({
    protocol         = string
    from_port        = number
    to_port          = number
    cidr_blocks      = optional(list(string))
    ipv6_cidr_blocks = optional(list(string))
    security_groups  = optional(list(string))
    self             = optional(bool)
    description      = optional(string)
  }))
  description = "List of egress rule objects for the default security group"
  default     = []
}