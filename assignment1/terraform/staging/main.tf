terraform {
  required_version = ">= 1.9.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.60"
    }
  }

  backend "s3" {
    bucket       = "acs730-tfstate-305951028316"
    key          = "assignment1/staging/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}

module "infrastructure" {
  source = "../modules/infrastructure"

  environment            = var.environment
  owner                  = var.owner
  vpc_cidr               = var.vpc_cidr
  instance_count         = var.instance_count
  instance_type          = var.instance_type
  create_artifact_bucket = var.create_artifact_bucket
}
