# Module `security`

Security Groups en chaîne (Internet → ALB → App → DB) et rôle IAM des instances.

- **ALB** : 80/443 depuis `allowed_ingress_cidrs`, sortie uniquement vers le SG App.
- **App** : port applicatif depuis le SG ALB uniquement ; sortie 80/443 (paquets, SSM) et vers le SG DB.
- **DB** : port DB depuis le SG App uniquement ; aucune sortie.
- **IAM** : rôle EC2 avec `AmazonSSMManagedInstanceCore` (administration par Session Manager, sans SSH) et lecture/écriture limitée au préfixe `app/` du bucket applicatif.

## Entrées

| Nom | Type | Défaut | Description |
|---|---|---|---|
| `name_prefix` | string | — | Préfixe `<projet>-<env>` |
| `vpc_id` | string | — | VPC cible |
| `allowed_ingress_cidrs` | list(string) | `["0.0.0.0/0"]` | Sources autorisées vers l'ALB |
| `app_port` | number | `80` | Port applicatif |
| `db_port` | number | `5432` | Port PostgreSQL |
| `assets_bucket_arn` | string | — | Bucket accessible par les instances |
| `tags` | map(string) | `{}` | Tags additionnels |

## Sorties

`alb_security_group_id`, `app_security_group_id`, `db_security_group_id`, `app_instance_profile_name`, `app_role_arn`.

## Exemple

```hcl
module "security" {
  source            = "../../modules/security"
  name_prefix       = "cloud5-dev"
  vpc_id            = module.network.vpc_id
  assets_bucket_arn = module.storage.bucket_arn
}
```
