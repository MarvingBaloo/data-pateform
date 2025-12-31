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
