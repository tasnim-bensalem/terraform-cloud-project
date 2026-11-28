# Tests obligatoires

Remplir la colonne « Résultat » et joindre les captures dans `docs/captures/`.

| # | Test | Procédure | Résultat attendu | Résultat obtenu |
|---|---|---|---|---|
| 1 | Format | `terraform fmt -check -recursive` | Aucune différence | |
| 2 | Validation | `terraform -chdir=environments/<env> validate` | `Success!` | |
| 2b | Tests hors ligne | `terraform -chdir=modules/network test` et `terraform -chdir=environments/dev test` | 5 tests passés | |
| 3 | Plan | `scripts/tf.sh test plan` | Plan sans erreur | |
| 4 | Accès Web | Ouvrir `terraform output -raw alb_url` | Page « Terraform Cloud Project » | |
| 5 | Répartition | `scripts/test-load-balancing.sh test 20` | ≥ 2 identifiants d'instance, 2 zones | |
| 6 | Panne | `scripts/test-failover.sh test` | Service toujours en 200 ; l'ASG remplace l'instance | |
| 7 | Auto Scaling | `scripts/test-scaling.sh test 3` puis `… test 2` | Nombre d'instances adapté | |
| 8 | Sécurité DB | `scripts/test-db-isolation.sh test` | Connexion impossible, `PubliclyAccessible = False` | |
| 9 | Destruction | `scripts/tf.sh test destroy` (ou workflow `destroy`) | `Destroy complete!`, aucune ressource taguée restante | |

## Résultats déjà obtenus (sans compte AWS)

| Test | Résultat |
|---|---|
| `terraform fmt -check -recursive` | OK, aucune différence (Terraform 1.12.2) |
| `terraform validate` bootstrap, dev, test, prod | `Success! The configuration is valid.` (fournisseur AWS 5.100.0) |
| `terraform test` module network | 3/3 : plan d'adressage conforme au cahier des charges, NAT unique / par zone, refus d'une seule zone |
| `terraform test` environnement dev | 2/2 : tags communs, refus d'un environnement invalide |

## Captures à produire (section 26)

Pipeline fmt/validate/plan réussis · VPC et sous-réseaux · ALB et target group *healthy* · ASG et instances (2 zones) · RDS dans les sous-réseaux privés · bucket d'état (versioning + objets par environnement) · page Web · test de panne.
