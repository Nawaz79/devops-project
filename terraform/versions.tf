terraform {
  required_version = ">= 1.10.0"

  # The bucket name is passed to "terraform init" with -backend-config.
  backend "s3" {
    key          = "devops-flask/terraform.tfstate"
    region       = "ap-south-1"
    encrypt      = true
    use_lockfile = true
  }

  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}
