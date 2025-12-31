module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "20.33.1"

  cluster_name    = var.cluster_name
  cluster_version = var.cluster_version

  # Accès réseau au Control Plane (API Server)
  cluster_endpoint_public_access  = true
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
      most_recent              = true
      service_account_role_arn = module.ebs_csi_irsa_role.iam_role_arn
    }
  }

  # --- Node Groups ---
  eks_managed_node_groups = {
    system = {
      name = "system-ng"
      # MODIFICATION : Passage à t3.small pour éviter les erreurs de capacité sur les nouveaux comptes
      instance_types = ["t3.small"]
      min_size       = 1
      max_size       = 3
      desired_size   = 2
      labels = {
        "role" = "system"
      }
    }

    workers = {
      name           = "workers-ng"
      instance_types = var.instance_types
      min_size       = var.min_size
      max_size       = var.max_size
      desired_size   = var.desired_size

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
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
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
