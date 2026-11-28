# Tests unitaires hors ligne (fournisseur simulé) : terraform test
mock_provider "aws" {
  mock_data "aws_region" {
    defaults = { name = "eu-west-3" }
  }
}

variables {
  name_prefix        = "cloud5-dev"
  vpc_cidr           = "10.20.0.0/16"
  availability_zones = ["eu-west-3a", "eu-west-3b"]
}

run "plan_adressage_cahier_des_charges" {
  command = plan

  assert {
    condition     = aws_subnet.this["public-eu-west-3a"].cidr_block == "10.20.1.0/24" && aws_subnet.this["public-eu-west-3b"].cidr_block == "10.20.2.0/24"
    error_message = "Sous-réseaux publics attendus : 10.20.1.0/24 et 10.20.2.0/24."
  }

  assert {
    condition     = aws_subnet.this["app-eu-west-3a"].cidr_block == "10.20.11.0/24" && aws_subnet.this["app-eu-west-3b"].cidr_block == "10.20.12.0/24"
    error_message = "Sous-réseaux App attendus : 10.20.11.0/24 et 10.20.12.0/24."
  }

  assert {
    condition     = aws_subnet.this["db-eu-west-3a"].cidr_block == "10.20.21.0/24" && aws_subnet.this["db-eu-west-3b"].cidr_block == "10.20.22.0/24"
    error_message = "Sous-réseaux DB attendus : 10.20.21.0/24 et 10.20.22.0/24."
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 1
    error_message = "Le mode 'single' doit créer une seule NAT Gateway."
  }

  assert {
    condition     = alltrue([for s in aws_subnet.this : s.map_public_ip_on_launch == false])
    error_message = "Aucun sous-réseau ne doit attribuer d'IP publique automatiquement."
  }
}

run "une_nat_par_zone_en_prod" {
  command = plan

  variables {
    nat_gateway_mode = "one_per_az"
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 2
    error_message = "Le mode 'one_per_az' doit créer une NAT par zone."
  }
}

run "refuse_une_seule_zone" {
  command = plan

  variables {
    availability_zones = ["eu-west-3a"]
  }

  expect_failures = [var.availability_zones]
}
