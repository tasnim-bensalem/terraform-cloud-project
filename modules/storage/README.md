# Module `storage`

Bucket S3 privé pour les ressources applicatives (préfixe `app/`) et les journaux de l'ALB (préfixe `alb/`).

- Blocage de l'accès public sur les 4 paramètres, ACL désactivées.
- Versioning activé, chiffrement SSE-S3 (AES-256).
- Politique refusant toute requête non HTTPS.
- Cycle de vie : journaux ALB supprimés après `logs_expiration_days`, anciennes versions après `noncurrent_version_expiration_days`, uploads multipart abandonnés après 7 jours.
- Nom unique : `<projet>-<env>-<suffix>-<account_id>`.

## Entrées

| Nom | Type | Défaut | Description |
|---|---|---|---|
| `name_prefix` | string | — | Préfixe `<projet>-<env>` |
| `bucket_suffix` | string | `assets` | Suffixe du nom |
| `force_destroy` | bool | `false` | Vider le bucket au destroy |
| `enable_alb_access_logs` | bool | `true` | Politique d'écriture des logs ALB |
| `logs_expiration_days` | number | `30` | Rétention des logs |
| `noncurrent_version_expiration_days` | number | `30` | Rétention des versions |
| `tags` | map(string) | `{}` | Tags additionnels |

## Sorties

`bucket_name`, `bucket_arn`, `alb_logs_bucket_name` (dépend de la politique du bucket, à utiliser pour les journaux ALB).

## Exemple

```hcl
module "storage" {
  source        = "../../modules/storage"
  name_prefix   = "cloud5-dev"
  force_destroy = true
}
```
