# Étape 1 : dépôt Git partagé et backend d'état

Objectif : à la fin de cette étape, vous avez un dépôt GitHub commun, vous savez toutes les deux travailler dessus par branches, et le bucket S3 qui stockera l'état Terraform existe dans le compte Learner Lab de **tasnim** (compte « hôte »).

> Hypothèse : c'est le compte de tasnim qui héberge l'infrastructure partagée. Si vous préférez celui de chaima, inversez simplement les rôles ci-dessous.

---

## 0. Installer les outils (les deux, chacune sur son PC)

| Outil | Vérification | Remarque |
|---|---|---|
| Git | `git --version` | |
| Terraform ≥ 1.10 | `terraform version` | https://developer.hashicorp.com/terraform/install |
| AWS CLI v2 | `aws --version` | https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html |

Sous Windows, utilisez **Git Bash** pour taper les commandes de ce guide.

---

## 1. Créer le dépôt GitHub (tasnim)

1. Sur GitHub : **New repository** → nom `terraform-cloud-project` → **Private** → ne cochez *pas* « Add a README » (le projet en a déjà un) → **Create repository**.
2. **Settings → Collaborators → Add people** → saisir le compte GitHub de chaima. Chaima reçoit une invitation par e-mail et doit l'accepter.
3. **Settings → Actions → General → Disable actions** (temporaire). Le pipeline sera configuré à une étape suivante ; sans cela il s'exécuterait et échouerait à chaque push.

## 2. Envoyer le code initial (tasnim)

Décompressez `terraform-cloud-project.zip`, puis dans le dossier obtenu :

```bash
cd terraform-cloud-project
git init -b main                       # crée le dépôt local avec la branche main
git add .                              # prépare tous les fichiers (le .gitignore exclut états et secrets)
git status                             # vérifier : aucun .tfstate, aucun terraform.tfvars de bootstrap
git commit -m "chore: structure initiale du projet Terraform"
git remote add origin https://github.com/<compte-tasnim>/terraform-cloud-project.git
git push -u origin main                # envoie main sur GitHub et la suit par défaut
```

## 3. Récupérer le dépôt (chaima)

```bash
git clone https://github.com/<compte-tasnim>/terraform-cloud-project.git
cd terraform-cloud-project
```

## 4. Règle de travail à deux

On ne travaille jamais directement sur `main` : une branche par tâche, puis une Pull Request relue par l'autre.

```bash
git switch main && git pull            # partir de la dernière version
git switch -c feat/bootstrap-backend   # nouvelle branche pour la tâche
# ... modifications ...
git add bootstrap/
git commit -m "feat(bootstrap): bucket d'état S3 chiffré et versionné"
git push -u origin feat/bootstrap-backend
```

Puis sur GitHub : **Compare & pull request** → l'autre relit → **Merge**.

Protéger `main` (tasnim) : **Settings → Branches → Add rule** → `main` → cocher *Require a pull request before merging*. Sur un dépôt **privé**, cette option demande GitHub Pro, gratuit avec le *GitHub Student Developer Pack*. Sinon, rendez le dépôt public (il ne contient aucun secret) ou appliquez la règle par discipline.

---

## 5. Connecter le PC au Learner Lab (les deux)

À faire **à chaque nouvelle session de lab**, car les identifiants expirent (~4 h).

1. Dans AWS Academy : **Learner Lab → Start Lab**, attendre le voyant vert.
2. **AWS Details → AWS CLI : Show** → copier le bloc `[default]` (3 lignes : `aws_access_key_id`, `aws_secret_access_key`, `aws_session_token`).
3. Le coller dans le fichier d'identifiants, en remplaçant l'ancien contenu :
   - Linux / macOS : `~/.aws/credentials`
   - Windows : `C:\Users\<vous>\.aws\credentials`
4. Fixer la région autorisée et vérifier :

```bash
aws configure set region us-east-1     # région autorisée par le Learner Lab
aws sts get-caller-identity            # affiche l'ID de compte et le rôle voclabs : la connexion marche
```

> Ces identifiants sont des **secrets** : ils restent dans `~/.aws/credentials`, jamais dans le dépôt, jamais dans un message.

---

## 6. Créer le bucket d'état (tasnim, compte hôte)

> Le Learner Lab refuse une permission S3 (`GetBucketObjectLockConfiguration`) que Terraform utilise après la création d'un bucket. Le bucket est donc **créé par un script AWS CLI**, puis **Terraform applique toute sa configuration de sécurité**. Détails : `bootstrap/README.md`.

Sur une branche (voir §4), depuis la racine du projet :

```bash
scripts/create-state-bucket.sh cloud5 us-east-1   # crée le bucket s'il n'existe pas (sinon ne fait rien)
cd bootstrap
cp terraform.tfvars.example terraform.tfvars      # fichier local, ignoré par Git
terraform init                                    # télécharge le fournisseur AWS (état local pour ce dossier)
terraform fmt -check                              # vérifie le formatage
terraform validate                                # vérifie la syntaxe et les types
terraform plan                                    # 6 ressources de configuration à créer, aucune suppression
terraform apply                                   # taper "yes" après relecture du plan
terraform output state_bucket                     # nom du bucket, ex. cloud5-tfstate-123456789012
```

Ce qui est configuré : bucket privé, versionné, chiffré, qui refuse les connexions non HTTPS, avec un historique de 90 jours. Coût : quelques centimes au plus.

Vérifier dans la console AWS : **S3 → cloud5-tfstate-… → Properties** (Versioning *Enabled*, Default encryption *SSE-KMS*) et **Permissions** (Block all public access *On*). Faites ici la capture « Backend distant ».

Committer le fichier de verrouillage des fournisseurs (pas l'état) :

```bash
git add .terraform.lock.hcl
git commit -m "chore(bootstrap): verrouille la version du fournisseur AWS"
git push
```

`bootstrap/terraform.tfstate` reste **uniquement sur le PC de tasnim** (il est ignoré par Git). Il ne contient aucun secret, mais gardez-le : il sert à modifier cette configuration plus tard.

## 7. Et chaima ?

- Pour l'infrastructure partagée, elle utilisera le bucket de tasnim via le pipeline (étape CI/CD).
- Pour ses essais personnels, elle peut refaire le §6 dans **son** compte : elle obtient son propre bucket `cloud5-tfstate-<son_id>`, totalement séparé.

## Problèmes fréquents

| Message | Solution |
|---|---|
| `ExpiredToken` / `InvalidClientTokenId` | Session de lab expirée : refaire le §5. |
| `AccessDenied` sur une région | Utiliser `us-east-1` (ou `us-west-2`). |
| `BucketAlreadyOwnedByYou` | Le bucket existe déjà dans ce compte : ne pas relancer le bootstrap ailleurs. |
| `AccessDenied ... GetBucketObjectLockConfiguration` | Limite du Learner Lab : créer le bucket avec `scripts/create-state-bucket.sh`, jamais avec une ressource `aws_s3_bucket`. |
