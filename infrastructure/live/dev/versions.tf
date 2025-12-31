terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source = "hashicorp/aws"
      # IMPORTANT : On force la version 5.x (ex: 5.80) et on interdit la v6.0+
      # Cela résoudra l'erreur "Unsupported block type"
      version = "~> 5.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = ">= 2.20"
    }
  }
}
