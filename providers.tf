provider "aws" {
  region = var.aws_region
  default_tags {
    tags = local.tags
  }
}

//this file is used to store information about providers ( with for example region and tags). We can say here what user can run script, etc.