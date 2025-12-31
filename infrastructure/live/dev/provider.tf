provider "aws" {
  region = "eu-west-3"

  # Best Practice 200k : Tagging automatique de TOUTES les ressources
  # Permet de filtrer les coûts par projet et environnement dans la console AWS Billing.
  default_tags {
    tags = {
      Project     = "data-platform-200k"
      Environment = "dev"
      ManagedBy   = "Terraform"
      Owner       = "DataEngineeringTeam"
    }
  }
}
