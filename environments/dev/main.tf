# Code identique pour dev, test et prod : seules terraform.tfvars et la cle d'etat changent.

locals {
  name_prefix = "${var.project_name}-${var.environment}"

  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
    Owner       = var.owner
  }
}

data "aws_availability_zones" "available" {
  state = "available"
}

module "network" {
  source = "../../modules/network"

  name_prefix        = local.name_prefix
  vpc_cidr           = var.vpc_cidr
  availability_zones = slice(data.aws_availability_zones.available.names, 0, var.az_count)
  nat_gateway_mode   = var.nat_gateway_mode
}

module "security" {
  source = "../../modules/security"

  name_prefix           = local.name_prefix
  vpc_id                = module.network.vpc_id
  allowed_ingress_cidrs = var.allowed_ingress_cidrs
}

module "load_balancer" {
  source = "../../modules/load-balancer"

  name_prefix         = local.name_prefix
  vpc_id              = module.network.vpc_id
  public_subnet_ids   = module.network.public_subnet_ids
  security_group_id   = module.security.alb_security_group_id
  deletion_protection = var.protect_resources
}

module "compute" {
  source = "../../modules/compute"

  name_prefix           = local.name_prefix
  project_name          = var.project_name
  environment           = var.environment
  app_subnet_ids        = module.network.app_subnet_ids
  security_group_id     = module.security.app_security_group_id
  instance_profile_name = var.instance_profile_name
  target_group_arns     = [module.load_balancer.target_group_arn]
  instance_type         = var.instance_type
  min_size              = var.min_size
  max_size              = var.max_size
  tags                  = local.common_tags
}

module "database" {
  source = "../../modules/database"

  name_prefix                 = local.name_prefix
  db_subnet_ids               = module.network.db_subnet_ids
  security_group_id           = module.security.db_security_group_id
  db_instance_class           = var.db_instance_class
  multi_az                    = var.db_multi_az
  backup_retention_period     = var.db_backup_retention_days
  manage_master_user_password = false
  deletion_protection         = var.protect_resources
  skip_final_snapshot         = !var.protect_resources
  tags                        = local.common_tags
}

module "storage" {
  source = "../../modules/storage"

  name_prefix   = local.name_prefix
  force_destroy = !var.protect_resources
  tags          = local.common_tags
}
