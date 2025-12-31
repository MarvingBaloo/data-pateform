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
