# Terraform Cloud Project : plateforme Web hautement disponible sur AWS

![Architecture](docs/architecture.png)

Infrastructure modulaire, sécurisée et reproductible décrite avec Terraform, validée et déployée par un pipeline GitHub Actions. Une application Web (nginx) est servie par un Application Load Balancer. Les instances et la base PostgreSQL sont dans des sous-réseaux privés répartis sur deux zones de disponibilité, et le même code sert trois environnements : dev, test et prod.

Projet réalisé par **tasnim** et **chaima** sur **AWS Academy Learner Lab** (région `us-east-1`, budget de 50 $ par compte).

## Architecture

```
Internet ─▶ ALB (subnets publics A/B) ─▶ ASG EC2 nginx (subnets privés App A/B) ─▶ RDS PostgreSQL (subnets privés DB A/B)
                                                  │ sortie : NAT Gateway (1 en dev/test, 1 par zone en prod)
                                                  └─▶ S3 (endpoint Gateway)
État Terraform : S3 versionné, chiffré, verrou natif (une clé par environnement)
Pipeline : GitHub Actions ─(secrets de session du lab)─▶ AWS
```

| Sous-réseau | dev | test | prod |
|---|---|---|---|
| VPC | 10.20.0.0/16 | 10.30.0.0/16 | 10.40.0.0/16 |
| Public A / B | 10.20.1.0/24 · 10.20.2.0/24 | 10.30.1.0/24 · 10.30.2.0/24 | 10.40.1.0/24 · 10.40.2.0/24 |
| App A / B | 10.20.11.0/24 · 10.20.12.0/24 | 10.30.11.0/24 · 10.30.12.0/24 | 10.40.11.0/24 · 10.40.12.0/24 |
| DB A / B (sans route Internet) | 10.20.21.0/24 · 10.20.22.0/24 | 10.30.21.0/24 · 10.30.22.0/24 | 10.40.21.0/24 · 10.40.22.0/24 |

Chaîne de sécurité : Internet → `sg-alb` (80/443) → `sg-app` (80, depuis `sg-alb` uniquement) → `sg-db` (5432, depuis `sg-app` uniquement). RDS n'est pas publiquement accessible.

## Arborescence

```
terraform-cloud-project/
├── .github/workflows/terraform.yml   # pipeline : fmt, validate, tests, plan ; apply/destroy manuels
├── bootstrap/                        # sécurité du bucket d'état (versioning, chiffrement, blocage public, HTTPS)
├── modules/
│   ├── network/        # VPC, subnets, IGW, NAT, routes, endpoint S3
│   ├── security/       # Security Groups ALB, App, DB
│   ├── load-balancer/  # ALB, listener HTTP, target group, health check
│   ├── compute/        # Launch Template AL2023, user_data nginx, ASG, scaling CPU
│   ├── database/       # RDS PostgreSQL, subnet group, parameter group
│   └── storage/        # bucket S3 applicatif, versioning, chiffrement, cycle de vie
├── environments/
│   ├── dev/  test/  prod/   # même code ; terraform.tfvars et backend.hcl propres à chacun
├── scripts/
│   ├── create-state-bucket.sh     # crée le bucket d'état
│   ├── update-github-secrets.sh   # recopie les identifiants du lab dans les secrets GitHub
│   └── test-*.sh                  # tests : répartition, panne, scaling, isolement DB
├── docs/architecture.png  # schéma d'architecture
├── .gitignore
├── README.md
└── LICENSE
```

Chaque module contient `main.tf`, `variables.tf` (entrées typées, décrites et validées), `outputs.tf`, `versions.tf` et un `README.md`.

## Prérequis

| Élément | Version / remarque |
|---|---|
| Terraform | ≥ 1.10 (testé avec 1.12.2) ; `use_lockfile` exige 1.10 |
| Fournisseurs | `hashicorp/aws ~> 5.0`, `hashicorp/random ~> 3.6` |
| AWS CLI | v2 (utilisée aussi par le module storage et les scripts) |
| Shell | bash : **Git Bash** sous Windows |
| Compte AWS | AWS Academy Learner Lab, région `us-east-1` |
| GitHub | dépôt avec Actions activées ; GitHub CLI (`gh`) facultatif |

## Contraintes du Learner Lab et choix retenus

| Contrainte | Choix |
|---|---|
| Régions limitées à `us-east-1` / `us-west-2` | `aws_region = "us-east-1"`, validée dans les variables |
| Création de rôles IAM et d'OIDC interdite | Instances : profil existant `LabInstanceProfile`. Pipeline : identifiants de session du lab dans les secrets GitHub |
| Identifiants de session valables ~4 h | Mise à jour des secrets à chaque session (`scripts/update-github-secrets.sh`) |
| SCP refusant `s3:GetBucketObjectLockConfiguration` | Buckets créés par l'AWS CLI, puis configurés par Terraform |
| Secrets Manager / Enhanced Monitoring incertains | Mot de passe RDS généré par `random_password` ; pas d'Enhanced Monitoring |
| Descriptions AWS limitées à l'ASCII | Pas d'apostrophe ni d'accent dans les descriptions |

## Authentification (sans secret en clair)

- **En local** : dans le lab, *Start Lab → AWS Details → AWS CLI → Show*, copier le bloc dans `~/.aws/credentials`, puis `aws configure set region us-east-1` et `aws sts get-caller-identity`. L'état partagé se trouve dans le compte hôte `425201033629`.
- **Dans le pipeline** : secrets `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` et `AWS_SESSION_TOKEN`. **Les mettre à jour à chaque nouvelle session du lab** (à la main dans *Settings → Secrets and variables → Actions*, ou `bash scripts/update-github-secrets.sh`).
- **Base de données** : mot de passe généré par Terraform, jamais écrit dans Git ni affiché dans les plans (`terraform output -raw db_password`).

Aucune clé, aucun mot de passe et aucun fichier d'état ne sont versionnés (`.gitignore`).

## Backend distant

| Exigence | Mise en œuvre |
|---|---|
| Stockage distant | Bucket `cloud5-tfstate-425201033629` (us-east-1) |
| Chiffrement | SSE-KMS + `encrypt = true` + HTTPS obligatoire |
| Versioning | Activé |
| Verrouillage | Verrou natif S3 (`use_lockfile = true`) |
| Séparation des états | `dev/`, `test/`, `prod/terraform.tfstate` |
| Accès restreint | Bucket privé, compte hôte uniquement |

```bash
bash scripts/create-state-bucket.sh cloud5 us-east-1
cd bootstrap && cp terraform.tfvars.example terraform.tfvars
terraform init && terraform apply
```

## Déployer un environnement en local

```bash
cd environments/dev                          # ou test / prod
terraform init -backend-config=backend.hcl
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
terraform output alb_url
terraform destroy                            # à la fin de chaque séance
```

Prod a `protect_resources = true`. Pour la détruire : passer `protect_resources = false`, `apply`, puis `destroy`.

## Modules

| Module | Rôle | Sorties principales |
|---|---|---|
| `network` | VPC sur 2 zones, 6 subnets, IGW, NAT (`single` ou `one_per_az`), routes, endpoint S3 | `vpc_id`, `public_subnet_ids`, `app_subnet_ids`, `db_subnet_ids`, `nat_public_ips` |
| `security` | Security Groups en chaîne ALB → App → DB | `alb_security_group_id`, `app_security_group_id`, `db_security_group_id` |
| `load-balancer` | ALB public, listener HTTP 80, target group avec health check | `alb_url`, `target_group_arn` |
| `compute` | Launch Template (AL2023, IMDSv2, EBS chiffré, sans SSH), nginx, ASG multi-AZ, scaling CPU | `autoscaling_group_name` |
| `database` | RDS PostgreSQL privé, chiffré, SSL forcé | `db_endpoint`, `db_username`, `master_password` (sensible) |
| `storage` | Bucket S3 privé, versionné, chiffré, HTTPS obligatoire, cycle de vie | `bucket_name`, `bucket_arn` |

## Variables principales

| Variable | dev | test | prod |
|---|---|---|---|
| `vpc_cidr` | 10.20.0.0/16 | 10.30.0.0/16 | 10.40.0.0/16 |
| `nat_gateway_mode` | single | single | one_per_az |
| `instance_type` | t3.micro | t3.micro | t3.small |
| `min_size` / `max_size` | 2 / 3 | 2 / 4 | 2 / 4 |
| `db_instance_class` | db.t3.micro | db.t3.micro | db.t3.small |
| `db_multi_az` | false | false | true |
| `protect_resources` | false | false | true |

Communs : `aws_region = us-east-1`, `project_name = cloud5`, `instance_profile_name = LabInstanceProfile`. Les `terraform.tfvars` ne contiennent aucun secret.

## Pipeline CI/CD

Fichier unique : `.github/workflows/terraform.yml`.

| Déclencheur | Jobs |
|---|---|
| Pull Request vers `main`, push sur `main` | `fmt + validate + tests` → `plan (dev)`, `plan (test)`, `plan (prod)` publiés en artefact et en commentaire de PR |
| *Run workflow* : `environment` = dev / test / prod, `action` = plan / apply / destroy | plan, puis apply ou destroy du plan enregistré (branche `main` uniquement) |

- Aucun apply automatique : tout déploiement est lancé manuellement depuis `main`.
- Dépôt privé GitHub Free : pas de *Required reviewers* ; l'approbation repose sur le lancement manuel et la revue des PR.
- Si les identifiants ont expiré, le pipeline s'arrête avec un message demandant de mettre à jour les secrets `AWS_*`.

**Démonstration** : run #10 `apply` dev réussi (10 min 50 s), application accessible via l'ALB sur `us-east-1a` et `us-east-1b` ; run #11 `destroy` dev réussi. Tests réalisés : panne d'instance (remplacement automatique), scaling (3 instances), base injoignable depuis Internet.

## Coûts

AWS Pricing Calculator, us-east-1, 24 h/24 : [estimation détaillée](https://calculator.aws/#/estimate?id=12857654f82426e4f0aca20416e5d99a91f5110e)

| Poste | Dev (USD/mois) | Prod (USD/mois) |
|---|---|---|
| EC2 | 15,18 (2 × t3.micro) | 30,37 (2 × t3.small) |
| ALB | 16,66 | 16,66 |
| NAT Gateway | 33,30 (1) | 66,60 (2) |
| RDS PostgreSQL | 15,44 (db.t3.micro) | 57,16 (db.t3.small Multi-AZ) |
| S3 (5 Go) | 0,12 | 0,12 |
| **Total** | **80,70** | **170,91** |

Total dev + prod : **251,61 USD/mois**. La NAT Gateway est le poste principal. **Toujours lancer `destroy` en fin de séance.**

## Limites connues

- HTTP seulement : pas de nom de domaine ni de certificat ACM.
- dev et test n'ont qu'une NAT : la perte de sa zone coupe la sortie Internet des instances.
- RDS Multi-AZ seulement en prod ; prod planifiée mais pas déployée, pour le budget.
- Mot de passe RDS dans l'état Terraform (chiffré dans S3).
- Identifiants du pipeline : secrets de session, à renouveler toutes les ~4 h.
- L'application de démonstration n'utilise pas encore la base de données.

## Dépannage

| Problème | Solution |
|---|---|
| `ExpiredToken` / `InvalidClientTokenId` | Session du lab expirée : recopier le bloc AWS CLI et mettre à jour les secrets GitHub |
| `AccessDenied` à `terraform init` | Utiliser les identifiants du compte hôte 425201033629 |
| `AccessDenied ... GetBucketObjectLockConfiguration` | Créer le bucket par l'AWS CLI, pas avec `aws_s3_bucket` |
| `InvalidParameterValue ... description` | Retirer apostrophes et accents des descriptions |
| `Error acquiring the state lock` | Attendre ; sinon `terraform force-unlock <ID>` après vérification |
| Target group `unhealthy` / ALB 503 | Attendre 3 à 5 min (installation de nginx), vérifier la route NAT |
| `destroy` bloqué en prod | `protect_resources = false`, `apply`, puis `destroy` |
