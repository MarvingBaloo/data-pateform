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
