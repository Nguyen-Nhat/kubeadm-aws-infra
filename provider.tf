terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.30.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "2.6.2"
    }
    null = {
      source  = "hashicorp/null"
      version = "3.2.4"
    }
  }
}
provider "aws" {
  region = "ap-southeast-1"
}

provider "local" {}