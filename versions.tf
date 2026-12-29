terraform {
  required_version = ">= 1.9.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.80"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = merge(
      {
        Project   = "secure-cloud-vault"
        ManagedBy = "terraform"
        Security  = "ransomware-hardened"
      },
      var.tags
    )
  }
}
