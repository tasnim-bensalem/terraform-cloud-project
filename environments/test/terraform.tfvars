# test : validation fonctionnelle, proche de la prod mais réduit.
# À détruire dès la fin de la démonstration.
aws_region   = "eu-west-3"
project_name = "cloud5"
environment  = "test"
owner        = "equipe-cloud5"

vpc_cidr         = "10.30.0.0/16"
nat_gateway_mode = "single"

instance_type = "t3.micro"
min_size      = 2
max_size      = 4

db_instance_class        = "db.t3.micro"
db_multi_az              = false
db_backup_retention_days = 1

protect_resources = false
