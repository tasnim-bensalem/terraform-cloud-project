output "state_bucket" {
  description = "Nom du bucket du backend, à passer à terraform init (-backend-config=\"bucket=...\")."
  value       = data.aws_s3_bucket.state.id
}

output "aws_region" {
  description = "Région du bucket d'état."
  value       = var.aws_region
}
