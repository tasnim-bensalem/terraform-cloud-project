# Bootstrap du backend (AWS Academy Learner Lab)

À appliquer **une seule fois**, dans le compte qui héberge l'infrastructure partagée, avant les environnements.

| Exigence (§16.1) | Mise en œuvre |
|---|---|
| Stockage distant | Bucket S3 `<projet>-tfstate-<account_id>` |
| Chiffrement | SSE-KMS (clé `aws/s3`) + HTTPS obligatoire |
| Versioning | Activé, anciennes versions gardées 90 jours |
| Verrouillage | Verrou natif S3 (`use_lockfile = true`, Terraform ≥ 1.10), pas de DynamoDB |
| Séparation dev/test/prod | Une clé par environnement (`dev/terraform.tfstate`, ...) |
| Accès restreint | Bucket privé (blocage public, ACL désactivées), accessible seulement avec les identifiants du compte |

## Pourquoi un script + Terraform

Le Learner Lab applique une SCP qui refuse `s3:GetBucketObjectLockConfiguration`. Le fournisseur AWS appelle cette API après la création de toute ressource `aws_s3_bucket` et échoue (vérifié dans le code du fournisseur 4.67, 5.30, 5.100 et 6.20 : l'erreur n'est tolérée que hors partition `aws`). Donc :

1. `scripts/create-state-bucket.sh` crée le bucket avec l'AWS CLI (idempotent) ;
2. `bootstrap/` lit le bucket via la source de données `aws_s3_bucket` et gère par Terraform le versioning, le chiffrement, le blocage public, les ACL, le cycle de vie et la politique HTTPS.

Le lab interdit aussi la création de rôles IAM et de fournisseurs OIDC : le bootstrap n'en crée pas.

```bash
scripts/create-state-bucket.sh cloud5 us-east-1
cd bootstrap
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform plan      # 6 ressources de configuration à créer
terraform apply
terraform output state_bucket
```

`terraform destroy` dans ce dossier retire la configuration mais **ne supprime pas** le bucket. En fin de projet : `aws s3 rb s3://<bucket> --force` après avoir détruit tous les environnements (versions comprises : vider via la console si nécessaire).
