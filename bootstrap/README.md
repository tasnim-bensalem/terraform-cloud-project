# Bootstrap du backend (AWS Academy Learner Lab)

À appliquer **une seule fois**, dans le compte qui héberge l'infrastructure partagée, avant les environnements.

Crée le bucket S3 d'état `<projet>-tfstate-<account_id>` :

| Exigence (§16.1) | Mise en œuvre |
|---|---|
| Stockage distant | Bucket S3 dédié |
| Chiffrement | SSE-KMS (clé `aws/s3`) + HTTPS obligatoire |
| Versioning | Activé, anciennes versions gardées 90 jours |
| Verrouillage | Verrou natif S3 (`use_lockfile = true`, Terraform ≥ 1.10), pas de DynamoDB |
| Séparation dev/test/prod | Une clé par environnement (`dev/terraform.tfstate`, ...) |
| Accès restreint | Bucket privé (blocage public, ACL désactivées), accessible seulement avec les identifiants du compte |

**Contraintes Learner Lab** : création de rôles IAM et de fournisseur OIDC interdite, régions limitées à us-east-1 / us-west-2. Le bootstrap ne crée donc ni rôle ni OIDC (voir `docs/security.md`).

```bash
cd bootstrap
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform plan
terraform apply
terraform output state_bucket
```

`prevent_destroy` protège le bucket. En fin de projet : retirer ce bloc, puis vider le bucket et lancer `terraform destroy`.
