# Choix de sécurité

## Réseau (règles minimales du cahier des charges)

| Règle | Mise en œuvre |
|---|---|
| L'ALB accepte HTTP/HTTPS depuis Internet | `sg-alb` : entrée 80/443 depuis `allowed_ingress_cidrs` (défaut `0.0.0.0/0`), sortie uniquement vers `sg-app`. |
| Les instances n'acceptent le Web que depuis l'ALB | `sg-app` : entrée port 80 avec `referenced_security_group_id = sg-alb`. Instances dans des sous-réseaux privés, sans IP publique. |
| La base n'accepte que la couche applicative | `sg-db` : entrée 5432 depuis `sg-app` uniquement, aucune sortie. `publicly_accessible = false`, sous-réseaux DB sans route Internet. |
| Accès administratif limité et justifié | Pas de port 22 ni de paire de clés. Accès par **SSM Session Manager** (politique `AmazonSSMManagedInstanceCore`), authentifié par IAM et journalisé dans CloudTrail. Justification : dépannage des instances uniquement. |

## Secrets

- **Aucun secret dans Git** : `terraform.tfvars` ne contient que du dimensionnement ; `.gitignore` exclut états, plans, `.env`, clés.
- **Mot de passe RDS** : `manage_master_user_password = true`. RDS le génère et le stocke dans Secrets Manager. Il n'apparaît ni dans le code, ni dans l'état, ni dans les journaux. Seul l'ARN du secret est exposé.
- **Pipeline** : authentification par **OIDC GitHub → AWS** (aucune clé d'accès stockée). Les ARN des rôles et le nom du bucket sont des *variables* GitHub, pas des secrets : ce ne sont pas des informations sensibles.
- **Postes** : `aws sso login` ou profil temporaire. Ne jamais exporter de clé longue durée dans le dépôt.
- **Journaux** : `-no-color` et valeurs `sensitive` masquées par Terraform ; le plan n'affiche jamais le mot de passe RDS puisqu'il n'est pas connu de Terraform.

## Chiffrement

| Donnée | Chiffrement |
|---|---|
| État Terraform | SSE-KMS (clé `aws/s3`) + `encrypt = true` côté backend + HTTPS obligatoire (politique de bucket) |
| Bucket applicatif / journaux | SSE-S3 AES-256 (seul mode supporté par les journaux ALB) + HTTPS obligatoire |
| Base RDS | `storage_encrypted = true`, `rds.force_ssl = 1` (connexions TLS obligatoires) |
| Volumes EC2 | EBS gp3 chiffrés |
| HTTPS public | Listener 443 TLS 1.2/1.3 activé dès qu'un `certificate_arn` ACM est fourni (HTTP redirigé en 301) |

## S3

Les deux buckets (état et applicatif) bloquent l'accès public sur les 4 paramètres, désactivent les ACL (`BucketOwnerEnforced`), activent le versioning et refusent les requêtes non chiffrées. **Aucune exception d'accès public** n'est requise par le projet.

## IAM : moindre privilège

| Rôle | Peut être assumé par | Permissions |
|---|---|---|
| `<projet>-<env>-role-app` | EC2 | SSM Core + lecture/écriture S3 limitée au préfixe `app/` du bucket de son environnement |
| `<projet>-github-plan` | GitHub Actions : PR, branche `main` | `ReadOnlyAccess` + lecture/écriture des seuls objets `*/terraform.tfstate(.tflock)` |
| `<projet>-github-apply` | GitHub Actions : **uniquement** les jobs liés aux Environments `dev`, `test`, `prod` | Services du projet limités à la région, IAM limité aux rôles `<projet>-*-role-*`, `PassRole` vers EC2 seulement, S3 limité aux buckets `<projet>-<env>-*`, secrets RDS |

Limite connue : le rôle apply garde `ec2:*`, `rds:*`, `elasticloadbalancing:*` dans la région, car Terraform a besoin de nombreuses actions de description et de gestion. Une amélioration possible est d'ajouter une condition sur le tag `Project` (`aws:ResourceTag/Project`) ou un *permissions boundary*.

## Protection de la prod

- Environnement GitHub `prod` : reviewers obligatoires et branches de déploiement limitées à `main`.
- Branche `main` protégée : PR obligatoire, statut `fmt + validate` et `plan` requis.
- Le rôle apply ne peut pas être assumé hors d'un Environment GitHub (claim `sub` OIDC).
- `protect_resources = true` en prod : protection contre la suppression de l'ALB et de RDS, snapshot final, bucket non vidé.
