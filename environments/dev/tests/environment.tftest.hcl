# Test d'intégration hors ligne de l'environnement complet (fournisseur simulé).
# Lancer depuis environments/dev : terraform init -backend=false && terraform test
mock_provider "aws" {
  mock_data "aws_availability_zones" {
    defaults = { names = ["eu-west-3a", "eu-west-3b", "eu-west-3c"] }
  }
  mock_data "aws_region" {
    defaults = { name = "eu-west-3" }
  }
  mock_data "aws_caller_identity" {
    defaults = { account_id = "123456789012" }
  }
  mock_data "aws_ssm_parameter" {
    defaults = { value = "ami-0123456789abcdef0" }
  }
  mock_data "aws_elb_service_account" {
    defaults = { arn = "arn:aws:iam::009996457667:root" }
  }
  mock_data "aws_iam_policy_document" {
    defaults = { json = "{\"Version\":\"2012-10-17\",\"Statement\":[]}" }
  }
}

run "environnement_dev" {
  command = plan

  assert {
    condition     = module.database.db_name == "appdb"
    error_message = "La base initiale doit s'appeler appdb."
  }

  assert {
    condition     = local.common_tags["ManagedBy"] == "Terraform" && local.common_tags["Environment"] == "dev"
    error_message = "Tags communs incorrects."
  }
}

run "environnement_invalide_refuse" {
  command = plan

  variables {
    environment = "staging"
  }

  expect_failures = [var.environment]
}
