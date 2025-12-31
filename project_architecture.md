# PROJET : Data Platform 200k
# AUTO-GENERATED

STRUCTURE DU PROJET
===================
data-platform-200k/
    .pre-commit-config.yaml
    ops/
        docker/
        scripts/
    kubernetes/
        overlays/
            prod/
            dev/
        system-components/
        apps/
    infrastructure/
        live/
            prod/
            dev/
                outputs.tf
                main.tf
                versions.tf
                provider.tf
            global/
                backend/
                    main.tf
                    provider.tf
        modules/
            networking/
                outputs.tf
                main.tf
                versions.tf
                variables.tf
            storage/
            k8s-cluster/
                outputs.tf
                main.tf
                versions.tf
                variables.tf
            s3-datalake/
                outputs.tf
                main.tf
                variables.tf
    data-apps/
        dbt-analytics/
        spark-jobs/
            src/
        airflow-dags/
        flink-streaming/
            src/

================================================================================
CONTENU DES FICHIERS
================================================================================

--- [.pre-commit-config.yaml] ---
repos:
  # Hooks standards (Nettoyage de base)
  - repo: https://github.com/pre-commit/pre-commit-hooks
    rev: v4.5.0
    hooks:
      - id: trailing-whitespace
      - id: end-of-file-fixer
      - id: check-yaml
      - id: check-added-large-files
        args: ['--maxkb=10000']

  # Hooks Terraform (Qualité Infra)
  - repo: https://github.com/antonbabenko/pre-commit-terraform
    rev: v1.86.0
    hooks:
      - id: terraform_fmt
      - id: terraform_validate
      - id: terraform_tflint

  # Hooks Python (Qualité Code Data)
  - repo: https://github.com/psf/black
    rev: 23.12.1
    hooks:
      - id: black
--------------------

--- [infrastructure/live/dev/outputs.tf] ---
output "cluster_endpoint" {
  description = "URL de l'API Kubernetes"
  value       = module.eks_cluster.cluster_endpoint
}

output "cluster_name" {
  description = "Nom du cluster (utile pour mettre à jour kubeconfig)"
  value       = module.eks_cluster.cluster_name
}

output "region" {
  description = "Région AWS"
  value       = "eu-west-3"
}

output "vpc_id" {
  description = "ID du VPC créé"
  value       = module.networking.vpc_id
}
--------------------

--- [infrastructure/live/dev/main.tf] ---
# --- MODULE RÉSEAU (VPC) ---
module "networking" {
  source = "../../modules/networking"

  environment  = "dev"
  region       = "eu-west-3"
  cluster_name = "data-platform-dev"

  vpc_cidr           = "10.0.0.0/16"
  availability_zones = ["eu-west-3a", "eu-west-3b", "eu-west-3c"]
  private_subnets    = ["10.0.0.0/20", "10.0.16.0/20", "10.0.32.0/20"]
  public_subnets     = ["10.0.48.0/20", "10.0.64.0/20", "10.0.80.0/20"]
}

# --- MODULE KUBERNETES (EKS) ---
module "eks_cluster" {
  source = "../../modules/k8s-cluster"

  # Variables globales
  environment  = "dev"
  region       = "eu-west-3"
  cluster_name = "data-platform-dev"

  # Version figée
  cluster_version = "1.30"

  # Connexion au Réseau
  vpc_id             = module.networking.vpc_id
  private_subnet_ids = module.networking.private_subnets

  # Dimensionnement (Dev) - t3.small / On-Demand
  instance_types = ["t3.small"]
  min_size       = 1
  max_size       = 3
  desired_size   = 2
}

# --- GÉNÉRATEUR D'ID ALÉATOIRE ---
# Permet d'avoir un nom de bucket unique au monde
resource "random_id" "bucket_suffix" {
  byte_length = 4
}

# --- MODULE STOCKAGE (Data Lake S3) ---
module "s3_datalake" {
  source = "../../modules/s3-datalake"

  environment = "dev"

  # Nom final ex: data-platform-lake-dev-a1b2c3d4
  bucket_name = "data-platform-lake-dev-${random_id.bucket_suffix.hex}"

  # En dev, on autorise Terraform à supprimer le bucket même s'il y a des fichiers dedans
  force_destroy = true
}
--------------------

--- [infrastructure/live/dev/versions.tf] ---
terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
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
--------------------

--- [infrastructure/live/dev/provider.tf] ---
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
--------------------

--- [infrastructure/live/global/backend/main.tf] ---
# --- GÉNÉRATEUR D'ID ALÉATOIRE ---
# Pour garantir l'unicité mondiale du nom du bucket
resource "random_id" "suffix" {
  byte_length = 4
}

# --- S3 BUCKET (POUR LE STATE) ---
resource "aws_s3_bucket" "terraform_state" {
  bucket = "data-platform-tfstate-${random_id.suffix.hex}"

  # Protection contre la suppression accidentelle
  # C'est le fichier le plus important de l'infrastructure
  lifecycle {
    prevent_destroy = true
  }
}

# Versioning OBLIGATOIRE pour un backend Terraform
# Permet de revenir en arrière si le fichier d'état est corrompu
resource "aws_s3_bucket_versioning" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id
  versioning_configuration {
    status = "Enabled"
  }
}

# Chiffrement des données sensibles contenues dans le state
resource "aws_s3_bucket_server_side_encryption_configuration" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Blocage de l'accès public
resource "aws_s3_bucket_public_access_block" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# --- DYNAMODB TABLE (POUR LE LOCKING) ---
# Empêche deux développeurs (ou la CI) de lancer un apply en même temps
resource "aws_dynamodb_table" "terraform_locks" {
  name         = "terraform-locks"
  billing_mode = "PAY_PER_REQUEST" # Pas de frais fixes, idéal pour du locking
  hash_key     = "LockID"

  attribute {
    name = "LockID"
    type = "S"
  }
}

# --- OUTPUTS ---
# Pour récupérer facilement le nom du bucket généré
output "s3_bucket_name" {
  value = aws_s3_bucket.terraform_state.id
}

output "dynamodb_table_name" {
  value = aws_dynamodb_table.terraform_locks.name
}
--------------------

--- [infrastructure/live/global/backend/provider.tf] ---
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
--------------------

--- [infrastructure/modules/networking/outputs.tf] ---
output "vpc_id" {
  description = "L'ID du VPC créé"
  value       = module.vpc.vpc_id
}

output "private_subnets" {
  description = "Liste des IDs des sous-réseaux privés (pour les workers K8s)"
  value       = module.vpc.private_subnets
}

output "public_subnets" {
  description = "Liste des IDs des sous-réseaux publics (pour les Load Balancers)"
  value       = module.vpc.public_subnets
}

output "vpc_cidr_block" {
  description = "Le bloc CIDR du VPC"
  value       = module.vpc.vpc_cidr_block
}
--------------------

--- [infrastructure/modules/networking/main.tf] ---
module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "5.5.1"

  name = "${var.environment}-vpc"
  cidr = var.vpc_cidr

  azs             = var.availability_zones
  private_subnets = var.private_subnets
  public_subnets  = var.public_subnets

  # --- High Availability (Production Grade) ---
  # Pour un salaire de 200k, on vise la résilience maximale :
  # On déploie un NAT Gateway par Zone de Disponibilité (AZ).
  # Si une AZ tombe, les autres continuent d'avoir accès à internet.
  enable_nat_gateway     = true
  single_nat_gateway     = false
  one_nat_gateway_per_az = true

  # --- DNS ---
  # Requis pour que les nodes EKS puissent se trouver
  enable_dns_hostnames = true
  enable_dns_support   = true

  # --- Tags EKS (CRITIQUE) ---
  # Ces tags permettent à Kubernetes de découvrir automatiquement les sous-réseaux

  # Tags pour les Load Balancers Publics (Application Load Balancer)
  public_subnet_tags = {
    "kubernetes.io/role/elb" = 1
  }

  # Tags pour les Load Balancers Internes (Communication entre services)
  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = 1
    "karpenter.sh/discovery"          = var.cluster_name # Préparation pour Karpenter (Autoscaling)
  }

  tags = {
    Environment = var.environment
    Project     = "data-platform-200k"
    Terraform   = "true"
    # Tag indispensable pour que le Cloud Controller Manager AWS identifie le VPC
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
  }
}
--------------------

--- [infrastructure/modules/networking/versions.tf] ---
terraform {
  required_version = ">= 1.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0"
    }
  }
}
--------------------

--- [infrastructure/modules/networking/variables.tf] ---
variable "environment" {
  description = "Environnement de déploiement (ex: dev, prod)"
  type        = string
}

variable "region" {
  description = "Région AWS (ex: eu-west-3, us-east-1)"
  type        = string
}

variable "vpc_cidr" {
  description = "Bloc CIDR pour le VPC (ex: 10.0.0.0/16)"
  type        = string
}

variable "availability_zones" {
  description = "Liste des zones de disponibilité à utiliser"
  type        = list(string)
}

variable "private_subnets" {
  description = "Liste des CIDR pour les sous-réseaux privés (Workloads)"
  type        = list(string)
}

variable "public_subnets" {
  description = "Liste des CIDR pour les sous-réseaux publics (Load Balancers)"
  type        = list(string)
}

variable "cluster_name" {
  description = "Nom du cluster EKS (nécessaire pour le tagging des subnets)"
  type        = string
}
--------------------

--- [infrastructure/modules/k8s-cluster/outputs.tf] ---
output "cluster_endpoint" {
  description = "L'URL de l'API Server Kubernetes (pour kubectl)"
  value       = module.eks.cluster_endpoint
}

output "cluster_security_group_id" {
  description = "ID du Security Group du cluster"
  value       = module.eks.cluster_security_group_id
}

output "cluster_certificate_authority_data" {
  description = "Certificat d'autorité (CA) pour l'authentification TLS"
  value       = module.eks.cluster_certificate_authority_data
}

output "cluster_name" {
  description = "Nom du cluster Kubernetes"
  value       = module.eks.cluster_name
}

output "oidc_provider_arn" {
  description = "L'ARN du provider OIDC (Indispensable pour créer des rôles IAM pour les pods)"
  value       = module.eks.oidc_provider_arn
}
--------------------

--- [infrastructure/modules/k8s-cluster/main.tf] ---
module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "20.33.1"

  cluster_name    = var.cluster_name
  cluster_version = var.cluster_version

  # Accès réseau au Control Plane (API Server)
  cluster_endpoint_public_access = true
  cluster_endpoint_private_access = true

  # Réseau
  vpc_id     = var.vpc_id
  subnet_ids = var.private_subnet_ids

  # --- Sécurité & Identité ---
  enable_irsa = true

  # Donne les droits d'admin à celui qui lance Terraform
  enable_cluster_creator_admin_permissions = true

  # Mode d'authentification simplifié
  authentication_mode = "API_AND_CONFIG_MAP"

  # --- Add-ons EKS ---
  cluster_addons = {
    coredns = {
      most_recent = true
    }
    kube-proxy = {
      most_recent = true
    }
    vpc-cni = {
      most_recent = true
    }
    aws-ebs-csi-driver = {
      most_recent = true
      service_account_role_arn = module.ebs_csi_irsa_role.iam_role_arn
    }
  }

  # --- Node Groups ---
  eks_managed_node_groups = {
    system = {
      name = "system-ng"
      # MODIFICATION : Passage à t3.small pour éviter les erreurs de capacité sur les nouveaux comptes
      instance_types = ["t3.small"]
      min_size     = 1
      max_size     = 3
      desired_size = 2
      labels = {
        "role" = "system"
      }
    }

    workers = {
      name = "workers-ng"
      instance_types = var.instance_types
      min_size     = var.min_size
      max_size     = var.max_size
      desired_size = var.desired_size

      # MODIFICATION : Suppression de capacity_type = "SPOT"
      # On passe implicitement en ON_DEMAND pour éviter le rejet par AWS

      labels = {
        "role" = "worker"
      }
    }
  }

  tags = {
    Environment = var.environment
    Terraform   = "true"
  }
}

# --- IAM Role pour le driver de stockage (EBS CSI) ---
module "ebs_csi_irsa_role" {
  source = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "5.39.0"

  role_name             = "${var.cluster_name}-ebs-csi"
  attach_ebs_csi_policy = true

  oidc_providers = {
    ex = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["kube-system:ebs-csi-controller-sa"]
    }
  }
}
--------------------

--- [infrastructure/modules/k8s-cluster/versions.tf] ---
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
--------------------

--- [infrastructure/modules/k8s-cluster/variables.tf] ---
variable "region" {
  description = "Région AWS"
  type        = string
}

variable "environment" {
  description = "Environnement (dev/prod)"
  type        = string
}

variable "cluster_name" {
  description = "Nom du cluster EKS"
  type        = string
}

variable "cluster_version" {
  description = "Version de Kubernetes (ex: 1.30)"
  type        = string
  default     = "1.30"
}

variable "vpc_id" {
  description = "ID du VPC où déployer le cluster"
  type        = string
}

variable "private_subnet_ids" {
  description = "Liste des IDs des sous-réseaux privés pour les nodes"
  type        = list(string)
}

# --- Configuration des Node Groups (Scaling) ---

variable "instance_types" {
  description = "Type d'instances EC2 pour les workers (ex: t3.large)"
  type        = list(string)
  default     = ["t3.medium"]
}

variable "min_size" {
  description = "Nombre minimum de nodes"
  type        = number
  default     = 1
}

variable "max_size" {
  description = "Nombre maximum de nodes (Autoscaling)"
  type        = number
  default     = 5
}

variable "desired_size" {
  description = "Nombre de nodes au démarrage"
  type        = number
  default     = 2
}
--------------------

--- [infrastructure/modules/s3-datalake/outputs.tf] ---
output "bucket_id" {
  description = "Le nom du bucket (ID)"
  value       = aws_s3_bucket.this.id
}

output "bucket_arn" {
  description = "L'ARN du bucket (Identifiant unique Amazon)"
  value       = aws_s3_bucket.this.arn
}
--------------------

--- [infrastructure/modules/s3-datalake/main.tf] ---
resource "aws_s3_bucket" "this" {
  bucket        = var.bucket_name
  force_destroy = var.force_destroy

  tags = {
    Name        = var.bucket_name
    Environment = var.environment
    Module      = "s3-datalake"
  }
}

# --- Sécurité : Chiffrement par défaut ---
resource "aws_s3_bucket_server_side_encryption_configuration" "this" {
  bucket = aws_s3_bucket.this.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# --- Sécurité : Blocage total de l'accès public ---
# Un Data Lake ne doit JAMAIS être ouvert sur internet
resource "aws_s3_bucket_public_access_block" "this" {
  bucket = aws_s3_bucket.this.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# --- Versioning ---
# Permet de retrouver un fichier supprimé ou écrasé par erreur
resource "aws_s3_bucket_versioning" "this" {
  bucket = aws_s3_bucket.this.id
  versioning_configuration {
    status = "Enabled"
  }
}

# --- Structure de dossiers (Medallion Architecture) ---
# Terraform crée des "objets vides" pour simuler des dossiers

resource "aws_s3_object" "bronze" {
  bucket       = aws_s3_bucket.this.id
  key          = "bronze/"
  content_type = "application/x-directory"
}

resource "aws_s3_object" "silver" {
  bucket       = aws_s3_bucket.this.id
  key          = "silver/"
  content_type = "application/x-directory"
}

resource "aws_s3_object" "gold" {
  bucket       = aws_s3_bucket.this.id
  key          = "gold/"
  content_type = "application/x-directory"
}

resource "aws_s3_object" "scripts" {
  bucket       = aws_s3_bucket.this.id
  key          = "scripts/"
  content_type = "application/x-directory"
}
--------------------

--- [infrastructure/modules/s3-datalake/variables.tf] ---
variable "bucket_name" {
  description = "Nom unique du bucket S3 (doit être unique mondialement)"
  type        = string
}

variable "environment" {
  description = "L'environnement de déploiement (dev, staging, prod)"
  type        = string
}

variable "force_destroy" {
  description = "Permet de supprimer le bucket même s'il n'est pas vide (Utile pour le dev, dangereux pour la prod)"
  type        = bool
  default     = false
}
--------------------
