# --- GÉNÉRATEUR D'ID ALÉATOIRE ---
# Pour garantir l'unicité mondiale du nom du bucket
resource "random_id" "suffix" {
  byte_length = 4
}

# --- S3 BUCKET (POUR LE STATE) ---
resource "aws_s3_bucket" "terraform_state" {
  bucket = "data-platform-tfstate-${random_id.suffix.hex}"

  # Protection contre la suppression accidentelle
  # C'est le fichier le plus important de l'infrastructure
  lifecycle {
    prevent_destroy = true
  }
}

# Versioning OBLIGATOIRE pour un backend Terraform
# Permet de revenir en arrière si le fichier d'état est corrompu
resource "aws_s3_bucket_versioning" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id
  versioning_configuration {
    status = "Enabled"
  }
}

# Chiffrement des données sensibles contenues dans le state
resource "aws_s3_bucket_server_side_encryption_configuration" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Blocage de l'accès public
resource "aws_s3_bucket_public_access_block" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# --- DYNAMODB TABLE (POUR LE LOCKING) ---
# Empêche deux développeurs (ou la CI) de lancer un apply en même temps
resource "aws_dynamodb_table" "terraform_locks" {
  name         = "terraform-locks"
  billing_mode = "PAY_PER_REQUEST" # Pas de frais fixes, idéal pour du locking
  hash_key     = "LockID"

  attribute {
    name = "LockID"
    type = "S"
  }
}

# --- OUTPUTS ---
# Pour récupérer facilement le nom du bucket généré
output "s3_bucket_name" {
  value = aws_s3_bucket.terraform_state.id
}

output "dynamodb_table_name" {
  value = aws_dynamodb_table.terraform_locks.name
}
