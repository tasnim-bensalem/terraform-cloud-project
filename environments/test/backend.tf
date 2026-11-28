# Configuration partielle : le nom du bucket (unique, créé par bootstrap/) est
# fourni à l'init :  terraform init -backend-config="bucket=<state_bucket>"
terraform {
  backend "s3" {
    key          = "test/terraform.tfstate"
    region       = "eu-west-3"
    encrypt      = true
    use_lockfile = true
  }
}
