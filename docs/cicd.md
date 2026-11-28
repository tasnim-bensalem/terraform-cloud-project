# Pipeline CI/CD (GitHub Actions)

Fichiers : `.github/workflows/terraform.yml` (orchestration), `.github/workflows/terraform-apply.yml` (apply réutilisable), `.github/actions/terraform-setup` (install + OIDC + init).

## Déroulé

| Événement | Jobs |
|---|---|
| Pull Request vers `main` | `fmt + validate` (fmt -check, validate x3, terraform test) → `plan` dev/test/prod en parallèle → plan publié en artefact, résumé de job et commentaire de PR |
| Push sur `main` (merge) | contrôles → plans → **apply dev** (automatique) → **apply test** (approbation) → **apply prod** (approbation, `main` uniquement) |
| Exécution manuelle (`workflow_dispatch`) | Choix de l'environnement et de l'action `plan`, `apply` ou `destroy`. `destroy` produit un plan de destruction puis l'applique après approbation. |

Chaque apply applique **exactement** le plan relu (`terraform apply tfplan`). Si l'état a changé entre-temps, Terraform refuse le plan périmé.

Étapes obligatoires du cahier des charges : 1 checkout, 2 setup-terraform, 3 OIDC, 4 `fmt -check -recursive`, 5 `init`, 6 `validate`, 7 `plan -out=tfplan`, 8 `show > plan.txt` + artefact, 9 approbation manuelle test/prod.

## Configuration du dépôt (une fois)

1. Appliquer `bootstrap/` (voir `bootstrap/README.md`) et noter les sorties.
2. **Settings → Secrets and variables → Actions → Variables** :
   | Variable | Valeur |
   |---|---|
   | `AWS_REGION` | `eu-west-3` |
   | `TF_STATE_BUCKET` | sortie `state_bucket` |
   | `AWS_PLAN_ROLE_ARN` | sortie `plan_role_arn` |
   | `AWS_APPLY_ROLE_ARN` | sortie `apply_role_arn` |
3. **Settings → Environments** : créer `dev`, `test`, `prod`.
   - `dev` : aucune règle (déploiement automatique après merge), ou un reviewer pour une « validation légère ».
   - `test` : *Required reviewers* (le binôme / l'encadrant).
   - `prod` : *Required reviewers* + *Deployment branches : Selected branches → main* + *Prevent self-review*.
4. **Settings → Branches → main** : PR obligatoire, checks requis `fmt + validate` et `plan (dev)`, `plan (test)`, `plan (prod)`, interdiction du force push.

## Lancer une destruction après la démo

Actions → Terraform → *Run workflow* → environnement `test`, action `destroy` → approuver le job `apply (test)`.

## Dépannage du pipeline

| Symptôme | Cause probable |
|---|---|
| `Not authorized to perform sts:AssumeRoleWithWebIdentity` | `github_repository` du bootstrap incorrect, ou job sans `environment` pour le rôle apply, ou workflow manuel lancé depuis une autre branche que `main`. |
| `Saved plan is stale` | L'état a changé après le plan : relancer le workflow. |
| Plan absent sur une PR venant d'un fork | GitHub ne délivre pas de jeton OIDC aux forks : travailler sur des branches du dépôt. |
| `fmt -check` échoue | Lancer `terraform fmt -recursive` en local et committer. |
