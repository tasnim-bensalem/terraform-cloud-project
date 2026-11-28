locals {
  major_version = split(".", var.engine_version)[0]
}

resource "aws_db_subnet_group" "this" {
  name        = "${var.name_prefix}-dbsubnet"
  description = "Sous-réseaux privés DB de ${var.name_prefix}"
  subnet_ids  = var.db_subnet_ids
  tags        = merge(var.tags, { Name = "${var.name_prefix}-dbsubnet" })
}

resource "aws_db_parameter_group" "this" {
  name        = "${var.name_prefix}-pg-postgres${local.major_version}"
  family      = "postgres${local.major_version}"
  description = "Paramètres PostgreSQL de ${var.name_prefix}"

  # Refuse toute connexion non chiffrée.
  parameter {
    name  = "rds.force_ssl"
    value = "1"
  }

  parameter {
    name  = "log_connections"
    value = "1"
  }

  tags = var.tags
}

resource "aws_db_instance" "this" {
  identifier     = "${var.name_prefix}-rds"
  engine         = "postgres"
  engine_version = var.engine_version
  instance_class = var.db_instance_class

  allocated_storage = var.allocated_storage
  storage_type      = "gp3"
  storage_encrypted = true

  db_name                     = var.db_name
  username                    = var.master_username
  manage_master_user_password = true # secret géré par RDS dans Secrets Manager

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [var.security_group_id]
  parameter_group_name   = aws_db_parameter_group.this.name
  publicly_accessible    = false
  multi_az               = var.multi_az

  backup_retention_period    = var.backup_retention_period
  auto_minor_version_upgrade = true
  deletion_protection        = var.deletion_protection
  skip_final_snapshot        = var.skip_final_snapshot
  final_snapshot_identifier  = var.skip_final_snapshot ? null : "${var.name_prefix}-rds-final"
  copy_tags_to_snapshot      = true
  apply_immediately          = !var.deletion_protection

  tags = merge(var.tags, { Name = "${var.name_prefix}-rds" })
}
