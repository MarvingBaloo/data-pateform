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
