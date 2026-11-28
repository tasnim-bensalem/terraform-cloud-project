# prod : environnement final, haute disponibilité (NAT par zone, RDS Multi-AZ).
aws_region   = "eu-west-3"
project_name = "cloud5"
environment  = "prod"
owner        = "equipe-cloud5"

vpc_cidr         = "10.40.0.0/16"
nat_gateway_mode = "one_per_az"

instance_type = "t3.small"
min_size      = 2
max_size      = 4

db_instance_class        = "db.t3.small"
db_multi_az              = true
db_backup_retention_days = 7

protect_resources = true

# HTTPS : renseigner un certificat ACM validé pour votre domaine.
# certificate_arn = "arn:aws:acm:eu-west-3:<account_id>:certificate/<id>"
