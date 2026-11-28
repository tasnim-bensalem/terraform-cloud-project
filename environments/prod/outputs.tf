output "environment" {
  value = var.environment
}

output "alb_url" {
  value = module.load_balancer.alb_url
}

output "vpc_id" {
  value = module.network.vpc_id
}

output "public_subnet_ids" {
  value = module.network.public_subnet_ids
}

output "app_subnet_ids" {
  value = module.network.app_subnet_ids
}

output "db_subnet_ids" {
  value = module.network.db_subnet_ids
}

output "nat_public_ips" {
  value = module.network.nat_public_ips
}

output "autoscaling_group_name" {
  value = module.compute.autoscaling_group_name
}

output "db_endpoint" {
  value = module.database.db_endpoint
}

output "db_username" {
  value = module.database.db_username
}

output "db_password" {
  value     = module.database.master_password
  sensitive = true
}

output "assets_bucket_name" {
  value = module.storage.bucket_name
}
