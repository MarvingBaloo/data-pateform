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
