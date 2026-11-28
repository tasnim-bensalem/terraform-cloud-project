# Module `load-balancer`

Application Load Balancer public, target group HTTP avec health check, listener HTTP et listener HTTPS optionnel.

- Sans `certificate_arn` : le listener 80 transmet au target group (cas de la démo, sans nom de domaine).
- Avec `certificate_arn` : le listener 80 redirige en 301 vers 443 (TLS 1.2/1.3).
- `drop_invalid_header_fields = true` pour se protéger des en-têtes malformés.

## Entrées

| Nom | Type | Défaut | Description |
|---|---|---|---|
| `name_prefix` | string | — | Préfixe (≤ 24 caractères) |
| `vpc_id` | string | — | VPC du target group |
| `public_subnet_ids` | list(string) | — | ≥ 2 sous-réseaux publics |
| `security_group_id` | string | — | SG de l'ALB |
| `app_port` | number | `80` | Port des cibles |
| `health_check_path` | string | `/` | Chemin du health check |
| `certificate_arn` | string | `null` | Certificat ACM (active HTTPS) |
| `access_logs_bucket` | string | `null` | Bucket des journaux d'accès |
| `deletion_protection` | bool | `false` | Protection suppression |
| `tags` | map(string) | `{}` | Tags additionnels |

## Sorties

`alb_dns_name`, `alb_url`, `alb_arn_suffix`, `target_group_arn`, `target_group_arn_suffix`.

## Exemple

```hcl
module "load_balancer" {
  source             = "../../modules/load-balancer"
  name_prefix        = "cloud5-dev"
  vpc_id             = module.network.vpc_id
  public_subnet_ids  = module.network.public_subnet_ids
  security_group_id  = module.security.alb_security_group_id
  access_logs_bucket = module.storage.alb_logs_bucket_name
}
```
