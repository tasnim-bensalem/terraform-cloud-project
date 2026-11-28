# Module `storage`

Bucket S3 prive (app/, logs/, backups/) : blocage public, ACL desactivees, versioning,
chiffrement SSE-S3, HTTPS obligatoire, cycle de vie (logs 30 j, backups en STANDARD_IA a 30 j,
anciennes versions 30 j). Nom : <projet>-<env>-assets-<account_id>.

Learner Lab : aws_s3_bucket est bloquee par une SCP. Le bucket est cree/supprime par l'AWS CLI
(terraform_data + scripts/s3-bucket.sh). Prerequis : AWS CLI et bash (Git Bash sous Windows).
