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
