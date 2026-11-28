# Module `database`

Instance RDS PostgreSQL dans un groupe de sous-réseaux privés, chiffrée, non publique, avec SSL forcé.

**Gestion du mot de passe** : `manage_master_user_password = true`. RDS génère le mot de passe et le stocke dans AWS Secrets Manager. Aucun secret n'est saisi, versionné ni écrit dans l'état Terraform. Le module ne sort que l'ARN du secret.

## Entrées

| Nom | Type | Défaut | Description |
|---|---|---|---|
| `name_prefix` | string | — | Préfixe `<projet>-<env>` |
| `db_subnet_ids` | list(string) | — | ≥ 2 sous-réseaux DB |
| `security_group_id` | string | — | SG de la base |
| `engine_version` | string | `16` | Version PostgreSQL |
| `db_instance_class` | string | `db.t3.micro` | Classe RDS |
| `allocated_storage` | number | `20` | Go (20 à 100) |
| `db_name` | string | `appdb` | Base initiale |
| `master_username` | string | `dbadmin` | Utilisateur admin |
| `multi_az` | bool | `false` | Haute disponibilité |
| `backup_retention_period` | number | `1` | Jours |
| `deletion_protection` | bool | `false` | Protection suppression |
| `skip_final_snapshot` | bool | `true` | Snapshot final |
| `tags` | map(string) | `{}` | Tags additionnels |

## Sorties

`db_endpoint`, `db_address`, `db_port`, `db_name`, `master_user_secret_arn`.

## Exemple

```hcl
module "database" {
  source            = "../../modules/database"
  name_prefix       = "cloud5-dev"
  db_subnet_ids     = module.network.db_subnet_ids
  security_group_id = module.security.db_security_group_id
}
```

Récupérer le mot de passe (poste administrateur autorisé) :

```bash
aws secretsmanager get-secret-value --secret-id "$(terraform output -raw db_secret_arn)" --query SecretString --output text
```
