output "environment" {
  description = "Environnement déployé."
  value       = var.environment
}

output "alb_url" {
  description = "URL publique de l'application."
  value       = module.load_balancer.alb_url
}

output "vpc_id" {
  description = "VPC de l'environnement."
  value       = module.network.vpc_id
}

output "autoscaling_group_name" {
  description = "ASG applicatif (tests de panne et de scaling)."
  value       = module.compute.autoscaling_group_name
}

output "db_endpoint" {
  description = "Endpoint privé RDS (non joignable depuis Internet)."
  value       = module.database.db_endpoint
}

output "db_secret_arn" {
  description = "ARN du secret Secrets Manager des identifiants RDS."
  value       = module.database.master_user_secret_arn
}

output "assets_bucket_name" {
  description = "Bucket S3 applicatif et journaux."
  value       = module.storage.bucket_name
}

output "nat_public_ips" {
  description = "IP publiques de sortie des instances."
  value       = module.network.nat_public_ips
}
