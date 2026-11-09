terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }

    terracurl = {
      source  = "devops-rob/terracurl"
      version = "~> 2.11"
    }

    # tls = {
    #   source  = "hashicorp/tls"
    #   version = "~> 4.0"
    # }
    # random = {
    #   source  = "hashicorp/random"
    #   version = "~> 3.5"
    # }
  }
}

provider "aws" {
  region = var.primary_region
}
