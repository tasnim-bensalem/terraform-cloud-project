# Estimation des coûts

> **Hypothèses** : région `eu-west-3` (Paris), tarifs à la demande, mois de 730 h, trafic de démonstration négligeable, hors niveau gratuit et hors taxes. Les prix unitaires sont des **ordres de grandeur à vérifier** dans l'[AWS Pricing Calculator](https://calculator.aws/) avant la soutenance : ils varient selon la région et dans le temps.

## Ressources facturables identifiées

| Ressource | Module | Facturation | Prix unitaire approx. |
|---|---|---|---|
| NAT Gateway | network | heure + Go traité | ~0,050 $/h + ~0,050 $/Go |
| IPv4 publique (EIP NAT, IP de l'ALB) | network, load-balancer | heure par adresse | 0,005 $/h |
| Application Load Balancer | load-balancer | heure + LCU | ~0,026 $/h + ~0,008 $/LCU-h |
| EC2 t3.micro / t3.small | compute | heure | ~0,012 $/h / ~0,024 $/h |
| EBS gp3 (8 Go par instance) | compute | Go-mois | ~0,09 $/Go-mois |
| RDS PostgreSQL db.t3.micro / db.t3.small | database | heure (x2 en Multi-AZ) | ~0,020 $/h / ~0,040 $/h |
| Stockage RDS gp3 (20 Go) | database | Go-mois (x2 en Multi-AZ) | ~0,13 $/Go-mois |
| Secret Secrets Manager (mot de passe RDS) | database | secret-mois | 0,40 $ |
| S3 (assets, logs, état) | storage, bootstrap | Go + requêtes | < 0,10 $ pour le projet |
| CloudWatch (métriques de base, alarmes du target tracking) | compute | alarme-mois | ~0,20 $ |
| Gratuit | — | VPC, subnets, IGW, route tables, SG, IAM, endpoint S3 Gateway, Launch Template, ASG | 0 $ |

## Estimation par environnement

| Poste | dev | test | prod |
|---|---|---|---|
| NAT Gateway | 1 → 36,5 $ | 1 → 36,5 $ | 2 → 73,0 $ |
| IPv4 publiques (NAT + ALB 2 zones) | 3 → 11,0 $ | 3 → 11,0 $ | 4 → 14,6 $ |
| ALB (+ LCU démo) | ~20 $ | ~20 $ | ~20 $ |
| EC2 (min_size = 2) | 2 × t3.micro → 17,2 $ | 2 × t3.micro → 17,2 $ | 2 × t3.small → 34,5 $ |
| EBS | 1,5 $ | 1,5 $ | 1,5 $ |
| RDS instance | db.t3.micro → 14,6 $ | db.t3.micro → 14,6 $ | db.t3.small Multi-AZ → 58,4 $ |
| RDS stockage | 2,7 $ | 2,7 $ | 5,3 $ |
| Secrets Manager, S3, CloudWatch | ~1 $ | ~1 $ | ~1,5 $ |
| **Total mensuel (24/7)** | **≈ 105 $** | **≈ 105 $** | **≈ 209 $** |
| **Coût horaire** | **≈ 0,14 $/h** | **≈ 0,14 $/h** | **≈ 0,29 $/h** |

Une démonstration de 4 heures sur `test` coûte donc environ **0,60 $**. Le même environnement oublié une semaine coûte environ **24 $**.

## Leviers de réduction

1. **Détruire `test` dès la fin de la démonstration** (exigence du projet) : workflow manuel `destroy` ou `scripts/tf.sh test destroy`.
2. Ne déployer `prod` que pour la soutenance, ou pas du tout (le plan suffit à démontrer la configuration).
3. Garder `nat_gateway_mode = "single"` hors prod : la NAT représente plus d'un tiers du coût.
4. Vérifier l'éligibilité du compte au niveau gratuit / crédits AWS (EC2 et RDS micro).
5. Une alerte de budget AWS Budgets (par ex. 20 $) est recommandée sur le compte étudiant.

## Contrôle après destruction

```bash
aws resourcegroupstaggingapi get-resources --tag-filters Key=Project,Values=cloud5 Key=Environment,Values=test \
  --query 'ResourceTagMappingList[].ResourceARN'
```

La liste doit être vide (hors snapshots éventuels et ressources `shared` du bootstrap).
