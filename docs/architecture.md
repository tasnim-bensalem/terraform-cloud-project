# Architecture

## Vue d'ensemble

```mermaid
flowchart TB
  user([Internet]) -->|HTTP/HTTPS| alb

  subgraph vpc["VPC 10.20.0.0/16 (dev) · eu-west-3"]
    igw[Internet Gateway]
    subgraph aza["Zone A"]
      pubA["Public A 10.20.1.0/24<br/>ALB · NAT"]
      appA["App A 10.20.11.0/24<br/>EC2 nginx"]
      dbA["DB A 10.20.21.0/24<br/>RDS primaire"]
    end
    subgraph azb["Zone B"]
      pubB["Public B 10.20.2.0/24<br/>ALB · (NAT en prod)"]
      appB["App B 10.20.12.0/24<br/>EC2 nginx"]
      dbB["DB B 10.20.22.0/24<br/>RDS standby (prod)"]
    end
    alb{{Application Load Balancer}}
    vpce[(Endpoint S3)]
  end

  igw --- pubA & pubB
  alb --- pubA & pubB
  alb -->|SG ALB → SG App :80| appA & appB
  appA & appB -->|SG App → SG DB :5432| dbA
  appA & appB -->|0.0.0.0/0 via NAT| pubA
  appA & appB --> vpce --> s3[(S3 assets + logs)]
  alb -. journaux .-> s3
  ssm[[SSM Session Manager]] -. administration .-> appA & appB
```

## Flux de déploiement

```mermaid
flowchart LR
  dev[Développeur] -->|branche + PR| gh[(GitHub)]
  gh -->|pull_request| ci1[fmt · validate · test · plan x3<br/>plan commenté sur la PR]
  gh -->|merge main| ci2[plan] --> d[apply dev<br/>auto] --> t[apply test<br/>approbation] --> p[apply prod<br/>approbation + main]
  ci1 & ci2 & d & t & p -->|OIDC, sans clé| aws[(AWS)]
  aws --- state[(S3 tfstate<br/>versionné · chiffré · verrou)]
```

## Choix structurants

| Sujet | Choix | Raison |
|---|---|---|
| Région | `eu-west-3` (Paris) | Exemple du backend dans le cahier des charges. Modifiable par `aws_region`. |
| Zones | 2 (variable `az_count`, 2 ou 3) | Minimum exigé, coût maîtrisé. |
| Sortie des sous-réseaux privés | 1 NAT en dev/test, 1 NAT par zone en prod | La NAT est le poste le plus cher ; la prod reste disponible si une zone tombe. |
| Couche DB | Sous-réseaux dédiés sans aucune route Internet | Isolation maximale de la base. |
| Endpoint S3 Gateway | Toujours présent | Gratuit, évite de facturer le trafic S3 (paquets AL2023, logs) via la NAT. |
| OS | Amazon Linux 2023 (AMI via paramètre SSM public) | AMI toujours à jour, pas d'ID codé en dur. |
| Base | PostgreSQL 16, mot de passe géré par Secrets Manager | Aucun secret dans Git ni dans l'état. |
| Administration | SSM Session Manager, pas de SSH | Aucun port d'administration ouvert, accès tracé. |
| Plages réseau | dev 10.20/16, test 10.30/16, prod 10.40/16 | Pas de chevauchement si les VPC sont un jour reliés. |
| Verrou d'état | Verrou natif S3 (`use_lockfile`) | Recommandé depuis Terraform 1.10, pas de table DynamoDB. |
