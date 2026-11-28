# Module `network`

Crée le socle réseau : VPC sur au moins deux zones, sous-réseaux publics, privés applicatifs et privés base de données, Internet Gateway, NAT Gateway(s), tables de routage et endpoint passerelle S3.

| Couche | netnum (/24) | Exemple avec 10.20.0.0/16 | Route par défaut |
|---|---|---|---|
| Public | 1, 2 | 10.20.1.0/24, 10.20.2.0/24 | Internet Gateway |
| App (privé) | 11, 12 | 10.20.11.0/24, 10.20.12.0/24 | NAT Gateway |
| DB (privé) | 21, 22 | 10.20.21.0/24, 10.20.22.0/24 | aucune (isolé) |

## Entrées

| Nom | Type | Défaut | Description |
|---|---|---|---|
| `name_prefix` | string | — | Préfixe `<projet>-<env>` |
| `vpc_cidr` | string | — | CIDR du VPC (/16) |
| `availability_zones` | list(string) | — | Au moins 2 zones |
| `nat_gateway_mode` | string | `single` | `single` (1 NAT, moins cher) ou `one_per_az` (HA) |
| `tags` | map(string) | `{}` | Tags additionnels |

## Sorties

`vpc_id`, `vpc_cidr`, `public_subnet_ids`, `app_subnet_ids`, `db_subnet_ids`, `nat_public_ips`.

## Exemple

```hcl
module "network" {
  source             = "../../modules/network"
  name_prefix        = "cloud5-dev"
  vpc_cidr           = "10.20.0.0/16"
  availability_zones = ["eu-west-3a", "eu-west-3b"]
  nat_gateway_mode   = "single"
}
```

> Coût : chaque NAT Gateway est facturée à l'heure + au Go traité. C'est le poste le plus cher de l'environnement dev.
