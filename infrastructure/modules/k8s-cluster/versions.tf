terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
    # Nécessaire pour gérer l'authentification (aws-auth) et les droits RBAC initiaux
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = ">= 2.20"
    }
    # Nécessaire si nous utilisons des certificats TLS internes
    tls = {
      source  = "hashicorp/tls"
      version = ">= 3.0"
    }
  }
}
