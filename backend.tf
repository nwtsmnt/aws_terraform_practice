terraform {
  required_version = ">= 1.14.0"
  
  required_providers{
    aws = {
      version = ">=4.48.0"
    }
  }

  backend "local" {
    path = "terraform.tfstate"
  }
}