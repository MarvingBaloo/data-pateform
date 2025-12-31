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
