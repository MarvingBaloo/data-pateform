output "bucket_id" {
  description = "Le nom du bucket (ID)"
  value       = aws_s3_bucket.this.id
}

output "bucket_arn" {
  description = "L'ARN du bucket (Identifiant unique Amazon)"
  value       = aws_s3_bucket.this.arn
}
