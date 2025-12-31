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
