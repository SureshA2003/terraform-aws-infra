terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    bucket         = "tf-state-infra-project"
    key            = "staging/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "terraform-state-lock"
    encrypt        = true
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = local.common_tags
  }
}

data "aws_caller_identity" "current" {}

locals {
  env = "staging"
  common_tags = {
    Environment = local.env
    Project     = "tf-aws-infra"
    ManagedBy   = "Terraform"
  }
}

module "vpc" {
  source = "../../modules/vpc"

  env                  = local.env
  vpc_cidr             = var.vpc_cidr
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  azs                  = var.azs
  tags                 = local.common_tags
}

module "ec2" {
  source = "../../modules/ec2"

  env                = local.env
  vpc_id             = module.vpc.vpc_id
  private_subnet_ids = module.vpc.private_subnet_ids
  instance_type      = var.ec2_instance_type
  key_name           = var.key_name
  desired_capacity   = 2
  min_size           = 1
  max_size           = 4
  tags               = local.common_tags
}

module "rds" {
  source = "../../modules/rds"

  env                     = local.env
  vpc_id                  = module.vpc.vpc_id
  private_subnet_ids      = module.vpc.private_subnet_ids
  allowed_security_groups = [module.ec2.security_group_id]
  instance_class          = var.rds_instance_class
  db_name                 = var.db_name
  db_username             = var.db_username
  db_password             = var.db_password
  multi_az                = false
  deletion_protection     = false
  tags                    = local.common_tags
}

module "s3" {
  source = "../../modules/s3"

  env         = local.env
  bucket_name = "app-assets"
  account_id  = data.aws_caller_identity.current.account_id
  tags        = local.common_tags
}
