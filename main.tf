module "network" {
  source = "./modules/network"

  vpc_cidr = "10.0.0.0/16"
  public_subnets = {
    "web-public-a" = { cidr = "10.0.0.0/24", az = "a" },
    "web-public-b" = { cidr = "10.0.1.0/24", az = "b" }
  }

  private_subnets = {
    "app-private-a" = { cidr = "10.0.10.0/24", az = "a" }
  }

  default_sg_ingress = [
    { protocol = "tcp", from_port = 80, to_port = 80, cidr_blocks = ["0.0.0.0/0"], description = "Allow HTTP" },
    { protocol = "tcp", from_port = 443, to_port = 443, cidr_blocks = ["0.0.0.0/0"], description = "Allow HTTPS" }
  ]
  default_sg_egress = [
    { protocol = "-1", from_port = 0, to_port = 0, cidr_blocks = ["0.0.0.0/0"], description = "Allow all outbound" }
  ]
}


//module "alb" {
//  source = "./modules/alb"
//}