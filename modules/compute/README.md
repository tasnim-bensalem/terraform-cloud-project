# Module `compute`

Launch Template (Amazon Linux 2023, IMDSv2 obligatoire, EBS chiffré, sans clé SSH), `user_data` installant nginx, Auto Scaling Group réparti sur les sous-réseaux privés et politique de scaling sur le CPU moyen.

La page de démo affiche le nom d'hôte, l'identifiant d'instance et la zone, ce qui permet d'observer la répartition des requêtes en actualisant la page.

## Entrées

| Nom | Type | Défaut | Description |
|---|---|---|---|
| `name_prefix` | string | — | Préfixe `<projet>-<env>` |
| `project_name`, `environment` | string | — | Affichés sur la page |
| `app_subnet_ids` | list(string) | — | ≥ 2 sous-réseaux privés |
| `security_group_id` | string | — | SG des instances |
| `instance_profile_name` | string | — | Profil IAM |
| `target_group_arns` | list(string) | — | Target groups de l'ALB |
| `instance_type` | string | `t3.micro` | t3/t3a nano→medium |
| `ami_ssm_parameter` | string | AL2023 x86_64 | Source de l'AMI |
| `min_size` / `max_size` | number | `2` / `4` | Bornes de l'ASG |
| `desired_capacity` | number | `null` | Capacité initiale (= `min_size`) |
| `cpu_target_value` | number | `60` | Cible CPU (%) |
| `root_volume_size` | number | `8` | Volume racine (Go) |
| `tags` | map(string) | `{}` | Tags additionnels |

## Sorties

`autoscaling_group_name`, `launch_template_id`, `ami_id`.

## Exemple

```hcl
module "compute" {
  source                = "../../modules/compute"
  name_prefix           = "cloud5-dev"
  project_name          = "cloud5"
  environment           = "dev"
  app_subnet_ids        = module.network.app_subnet_ids
  security_group_id     = module.security.app_security_group_id
  instance_profile_name = module.security.app_instance_profile_name
  target_group_arns     = [module.load_balancer.target_group_arn]
}
```

> `desired_capacity` est ignoré après création (`ignore_changes`) pour que le test Auto Scaling manuel ne soit pas annulé au prochain `apply`.
