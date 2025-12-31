provider "aws" {
  region = "eu-west-3"

  default_tags {
    tags = {
      Project     = "data-platform-200k"
      Environment = "global"
      Module      = "terraform-backend"
      ManagedBy   = "Terraform"
    }
  }
}
