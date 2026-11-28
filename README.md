# Terraform Cloud Project : plateforme Web hautement disponible sur AWS

Infrastructure modulaire, sécurisée et reproductible décrite avec Terraform, validée et déployée par un pipeline GitHub Actions. Elle héberge une application Web derrière un Application Load Balancer, avec des instances et une base de données dans des sous-réseaux privés, sur deux zones de disponibilité, pour trois environnements (dev, test, prod).

- Architecture détaillée et schémas : [docs/architecture.md](docs/architecture.md)
- Sécurité : [docs/security.md](docs/security.md)
- CI/CD : [docs/cicd.md](docs/cicd.md)
- Backend : [docs/backend.md](docs/backend.md)
- Coûts : [docs/costs.md](docs/costs.md)
- Tests : [docs/tests.md](docs/tests.md)

## Architecture

```
Internet ─▶ ALB (subnets publics A/B) ─▶ ASG EC2 nginx (subnets privés App A/B) ─▶ RDS PostgreSQL (subnets privés DB A/B)
                 │                              │ sortie : NAT Gateway (1 en dev/test, 1 par zone en prod)
                 └─ journaux ─▶ S3 ◀────────────┘ via endpoint S3
État Terraform : S3 versionné, chiffré, verrouillé (une clé par environnement)
Pipeline : GitHub Actions ─(OIDC)─▶ AWS
```

| Composant | dev (10.20.0.0/16) |
|---|---|
| Public A / B | 10.20.1.0/24 · 10.20.2.0/24 |
| App A / B | 10.20.11.0/24 · 10.20.12.0/24 |
| DB A / B | 10.20.21.0/24 · 10.20.22.0/24 |

test utilise 10.30.0.0/16 et prod 10.40.0.0/16, avec le même découpage.

## Arborescence

```
terraform-cloud-project/
├── .github/
│   ├── workflows/terraform.yml        # pipeline principal (PR, main, manuel)
│   ├── workflows/terraform-apply.yml  # apply réutilisable, lié aux Environments GitHub
│   └── actions/terraform-setup/       # install Terraform + OIDC + init
├── bootstrap/                         # bucket d'état + OIDC + rôles du pipeline (à appliquer en premier)
├── modules/
│   ├── network/        # VPC, subnets, IGW, NAT, routes, endpoint S3
│   ├── security/       # Security Groups, rôle IAM des instances
│   ├── load-balancer/  # ALB, listeners, target group, health check
│   ├── compute/        # Launch Template, user_data, ASG, scaling
│   ├── database/       # RDS, subnet group, parameter group
│   └── storage/        # S3, versioning, chiffrement, cycle de vie
├── environments/
│   ├── dev/ test/ prod/            # mêmes fichiers, tfvars et état distincts
│   └── terraform.tfvars.example    # modèle documenté, sans secret
├── scripts/            # tf.sh et scripts de tests (répartition, panne, scaling, DB)
├── docs/
├── .gitignore
├── README.md
└── LICENSE
```

## Prérequis

| Outil | Version |
|---|---|
| Terraform | ≥ 1.10 (testé avec 1.12.2 ; `use_lockfile` exige 1.10) |
| Fournisseur AWS | `~> 5.0` |
| AWS CLI | v2 |
| Compte AWS | droits administrateur pour le bootstrap, idéalement via IAM Identity Center (SSO) |
| GitHub | dépôt avec Actions activées et accès aux *Environments* |
| Outils des scripts | bash, curl |

## Authentification (sans secret en clair)

- **En local** : session temporaire, par exemple `aws configure sso` puis `aws sso login --profile cloud5` et `export AWS_PROFILE=cloud5`. Aucune clé n'est écrite dans le dépôt.
- **Dans le pipeline** : OIDC. GitHub fournit un jeton signé, AWS l'échange contre des identifiants temporaires d'un rôle limité (`plan` ou `apply`). Aucune clé stockée dans GitHub.
- **Base de données** : le mot de passe est généré par RDS et stocké dans Secrets Manager.

## Démarrage

### 1. Bootstrap du backend (une seule fois)

```bash
cd bootstrap
cp terraform.tfvars.example terraform.tfvars   # renseigner github_repository et owner
terraform init
terraform apply
terraform output      # state_bucket, plan_role_arn, apply_role_arn
```

Puis configurer les variables et Environments GitHub : voir [docs/cicd.md](docs/cicd.md).

### 2. Déployer un environnement en local

```bash
export TF_STATE_BUCKET=$(terraform -chdir=bootstrap output -raw state_bucket)

scripts/tf.sh dev init       # terraform init -backend-config="bucket=$TF_STATE_BUCKET"
terraform -chdir=environments/dev validate
scripts/tf.sh dev plan       # écrit tfplan et plan.txt
scripts/tf.sh dev apply      # applique exactement tfplan
scripts/tf.sh dev output     # alb_url, db_endpoint, ...
scripts/tf.sh dev destroy
```

Équivalent sans script : `cd environments/dev && terraform init -backend-config="bucket=..." && terraform plan -out=tfplan && terraform apply tfplan`.

Après la première initialisation, générer le fichier de verrouillage des fournisseurs pour toutes les plateformes de l'équipe et le committer :

```bash
terraform -chdir=environments/dev providers lock -platform=linux_amd64 -platform=darwin_arm64 -platform=windows_amd64
```

(à répéter pour test et prod).

### 3. Via le pipeline (méthode normale)

Branche → Pull Request (fmt, validate, tests, plans commentés) → revue → merge → apply dev automatique → apply test après approbation → apply prod après approbation. Détails : [docs/cicd.md](docs/cicd.md).

## Modules

| Module | Rôle | Sorties principales |
|---|---|---|
| [network](modules/network) | VPC multi-AZ, subnets public/app/db, IGW, NAT, routes, endpoint S3 | `vpc_id`, `public_subnet_ids`, `app_subnet_ids`, `db_subnet_ids` |
| [security](modules/security) | SG ALB → App → DB, rôle IAM EC2 (SSM + S3 `app/`) | `*_security_group_id`, `app_instance_profile_name` |
| [load-balancer](modules/load-balancer) | ALB, listener HTTP (+ HTTPS optionnel), target group | `alb_url`, `target_group_arn` |
| [compute](modules/compute) | Launch Template AL2023, user_data nginx, ASG, scaling CPU | `autoscaling_group_name` |
| [database](modules/database) | RDS PostgreSQL privé, chiffré, SSL forcé, secret géré | `db_endpoint`, `master_user_secret_arn` |
| [storage](modules/storage) | Bucket S3 privé, versionné, chiffré, cycle de vie | `bucket_name`, `bucket_arn` |

Chaque module contient `main.tf`, `variables.tf`, `outputs.tf`, `versions.tf` et un `README.md` (entrées, sorties, exemple).

## Variables principales

| Variable | dev | test | prod | Description |
|---|---|---|---|---|
| `aws_region` | eu-west-3 | eu-west-3 | eu-west-3 | Région |
| `project_name` | cloud5 | cloud5 | cloud5 | Préfixe de nommage |
| `environment` | dev | test | prod | Validé : dev/test/prod |
| `owner` | equipe-cloud5 | equipe-cloud5 | equipe-cloud5 | Tag Owner |
| `vpc_cidr` | 10.20.0.0/16 | 10.30.0.0/16 | 10.40.0.0/16 | Bloc réseau |
| `nat_gateway_mode` | single | single | one_per_az | Stratégie de sortie |
| `instance_type` | t3.micro | t3.micro | t3.small | Type EC2 |
| `min_size` / `max_size` | 2 / 3 | 2 / 4 | 2 / 4 | Bornes ASG |
| `db_instance_class` | db.t3.micro | db.t3.micro | db.t3.small | Classe RDS |
| `db_multi_az` | false | false | true | Haute dispo RDS |
| `protect_resources` | false | false | true | Protections suppression |
| `certificate_arn` | — | — | à fournir | Active HTTPS |

Modèle complet : [environments/terraform.tfvars.example](environments/terraform.tfvars.example). Les `terraform.tfvars` des environnements sont versionnés car ils ne contiennent que du dimensionnement, jamais de secret.

## Outputs

`alb_url`, `vpc_id`, `autoscaling_group_name`, `db_endpoint`, `db_secret_arn`, `assets_bucket_name`, `nat_public_ips`, `environment`.

## Conventions

- Noms : `<projet>-<environnement>-<ressource>` (ex. `cloud5-dev-alb`, `cloud5-dev-sg-app`).
- Tags appliqués partout via `default_tags` : `Project`, `Environment`, `Owner`, `ManagedBy = Terraform`.
- Variables en `snake_case`, typées, décrites, validées sur les valeurs critiques.
- Un commit = une modification cohérente (ex. `feat(network): ajoute une NAT par zone en prod`).

## Coûts et limites connues

Environ **0,14 $/h** pour dev ou test et **0,29 $/h** pour prod (détail : [docs/costs.md](docs/costs.md)). **Détruire `test` dès la fin de la démonstration.**

Limites :
- Sans nom de domaine ni certificat ACM, l'ALB n'est servi qu'en HTTP.
- dev et test n'ont qu'une NAT : la perte de sa zone coupe la sortie Internet des instances (pas le service Web).
- RDS n'est Multi-AZ qu'en prod.
- Le rôle `apply` du pipeline reste large sur EC2/RDS/ELB dans la région (voir [docs/security.md](docs/security.md)).
- L'application de démonstration n'utilise pas encore la base de données.
- L'état du bootstrap est local (migration décrite dans [docs/backend.md](docs/backend.md)).

## Dépannage

| Problème | Solution |
|---|---|
| `Error acquiring the state lock` | Un autre plan/apply tourne. Attendre, ou après vérification `terraform force-unlock <ID>`. |
| `Backend initialization required` | Relancer `scripts/tf.sh <env> init` (le nom du bucket doit être fourni). |
| `BucketAlreadyExists` au bootstrap | Le nom inclut l'ID de compte ; vérifier que `project_name` n'est pas déjà utilisé. |
| Target group `unhealthy` | Attendre ~3 min (user_data). Vérifier la route NAT et `systemctl status nginx` via Session Manager (EC2 → Connect → Session Manager). |
| ALB répond 502/503 | Aucune cible saine : voir ligne précédente, et l'onglet *Activity* de l'ASG. |
| `destroy` bloqué sur RDS ou l'ALB | `protect_resources = true` : le passer à `false`, `apply`, puis `destroy`. |
| `destroy` bloqué sur le bucket | `force_destroy` est `false` en prod : vider le bucket (versions comprises) ou passer `protect_resources = false`. |
| `InvalidParameterCombination` RDS | Version PostgreSQL non disponible pour la classe : ajuster `engine_version` dans le module. |
| Accès refusé dans le pipeline | Voir le tableau de dépannage de [docs/cicd.md](docs/cicd.md). |
- Mettre a jour les secrets AWS_* a chaque nouvelle session du lab.
