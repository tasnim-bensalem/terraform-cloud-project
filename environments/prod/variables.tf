variable "aws_region" {
  description = "Région AWS de déploiement."
  type        = string
  default     = "eu-west-3"

  validation {
    condition     = can(regex("^[a-z]{2}-[a-z]+-[0-9]$", var.aws_region))
    error_message = "aws_region doit être un code de région AWS valide (ex. eu-west-3)."
  }
}

variable "project_name" {
  description = "Préfixe de nommage du projet."
  type        = string
  default     = "cloud5"

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{2,11}$", var.project_name))
    error_message = "project_name : 3 à 12 caractères minuscules/chiffres, commençant par une lettre."
  }
}

variable "environment" {
  description = "Nom de l'environnement."
  type        = string

  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "environment doit valoir dev, test ou prod."
  }
}

variable "owner" {
  description = "Responsable de l'infrastructure (tag Owner), ex. nom de l'équipe ou du binôme."
  type        = string

  validation {
    condition     = length(trimspace(var.owner)) > 0
    error_message = "owner ne doit pas être vide."
  }
}

variable "vpc_cidr" {
  description = "Bloc réseau principal du VPC."
  type        = string
  default     = "10.20.0.0/16"
}

variable "az_count" {
  description = "Nombre de zones de disponibilité utilisées."
  type        = number
  default     = 2

  validation {
    condition     = var.az_count >= 2 && var.az_count <= 3
    error_message = "az_count doit valoir 2 ou 3."
  }
}

variable "nat_gateway_mode" {
  description = "'single' (économique) ou 'one_per_az' (hautement disponible)."
  type        = string
  default     = "single"
}

variable "allowed_ingress_cidrs" {
  description = "CIDR autorisés vers l'ALB."
  type        = list(string)
  default     = ["0.0.0.0/0"]
}

variable "certificate_arn" {
  description = "Certificat ACM optionnel pour activer HTTPS sur l'ALB."
  type        = string
  default     = null
}

variable "instance_type" {
  description = "Type d'instance EC2."
  type        = string
  default     = "t3.micro"
}

variable "min_size" {
  description = "Nombre minimal d'instances."
  type        = number
  default     = 2
}

variable "max_size" {
  description = "Nombre maximal d'instances."
  type        = number
  default     = 4
}

variable "db_instance_class" {
  description = "Classe RDS."
  type        = string
  default     = "db.t3.micro"
}

variable "db_multi_az" {
  description = "RDS Multi-AZ."
  type        = bool
  default     = false
}

variable "db_backup_retention_days" {
  description = "Rétention des sauvegardes RDS (jours)."
  type        = number
  default     = 1
}

variable "protect_resources" {
  description = "Active les protections contre la suppression (ALB, RDS, bucket non vidé, snapshot final). true en prod."
  type        = bool
  default     = false
}
