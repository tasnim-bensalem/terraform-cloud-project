# dev : développement et essais rapides, dimensionnement minimal.
# Aucune valeur sensible dans ce fichier.
aws_region   = "eu-west-3"
project_name = "cloud5"
environment  = "dev"
owner        = "equipe-cloud5"

vpc_cidr         = "10.20.0.0/16"
nat_gateway_mode = "single"

instance_type = "t3.micro"
min_size      = 2
max_size      = 3

db_instance_class        = "db.t3.micro"
db_multi_az              = false
db_backup_retention_days = 1

protect_resources = false
