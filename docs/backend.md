# Backend distant et état

| Exigence | Mise en œuvre |
|---|---|
| Stockage distant | Bucket S3 `<projet>-tfstate-<account_id>` créé par `bootstrap/` |
| Chiffrement | SSE-KMS par défaut sur le bucket + `encrypt = true` |
| Versioning | Activé, anciennes versions conservées 90 jours (restauration possible) |
| Verrouillage | `use_lockfile = true` : fichier `.tflock` S3 (Terraform ≥ 1.10) |
| Séparation dev/test/prod | Une clé par environnement : `dev/terraform.tfstate`, `test/…`, `prod/…` |
| Accès restreint | Politique IAM des rôles pipeline limitée aux objets d'état ; option `admin_principal_arns` pour refuser tout autre principal ; HTTPS obligatoire |

## Initialisation

Le nom du bucket est passé à l'init (configuration partielle) pour ne pas le coder en dur :

```bash
export TF_STATE_BUCKET=cloud5-tfstate-123456789012
terraform -chdir=environments/dev init -backend-config="bucket=$TF_STATE_BUCKET"
```

## État du bootstrap

Le bootstrap garde un état local (il crée le bucket dont il aurait besoin). Il ne contient aucun secret. Après le premier `apply`, on peut le migrer dans le bucket :

```hcl
# bootstrap/backend.tf
terraform {
  backend "s3" {
    key          = "bootstrap/terraform.tfstate"
    region       = "eu-west-3"
    encrypt      = true
    use_lockfile = true
  }
}
```

puis `terraform init -migrate-state -backend-config="bucket=<state_bucket>"`.

## Restaurer un état

```bash
aws s3api list-object-versions --bucket "$TF_STATE_BUCKET" --prefix dev/terraform.tfstate
aws s3api get-object --bucket "$TF_STATE_BUCKET" --key dev/terraform.tfstate --version-id <id> restored.tfstate
```
