terraform {
  required_version = ">= 1.14.0"

  required_providers {
    aws = {
      version = "~> 5.0"
    }
  }

  backend "local" {
    path = "terraform.tfstate"
  }
}