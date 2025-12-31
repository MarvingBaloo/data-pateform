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
