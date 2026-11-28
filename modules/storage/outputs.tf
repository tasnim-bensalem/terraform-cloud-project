output "bucket_name" {
  description = "Nom du bucket S3."
  value       = aws_s3_bucket.this.id
}

output "bucket_arn" {
  description = "ARN du bucket S3."
  value       = aws_s3_bucket.this.arn
}

output "alb_logs_bucket_name" {
  description = "Nom du bucket à passer à l'ALB pour ses journaux. Référence la politique du bucket : l'ALB n'est donc créé qu'une fois l'autorisation d'écriture en place."
  value       = aws_s3_bucket_policy.this.bucket
}
