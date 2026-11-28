variable "aws_region" {
  description = "Region AWS. Le Learner Lab n'autorise que us-east-1 et us-west-2."
  type        = string
  default     = "us-east-1"

  validation {
    condition     = contains(["us-east-1", "us-west-2"], var.aws_region)
    error_message = "Le Learner Lab n'autorise que us-east-1 ou us-west-2."
  }
}

variable "project_name" {
  description = "Prefixe de nommage du projet."
  type        = string
  default     = "cloud5"

  validation {
    condition     = can(regex("^[a-z][a-z0-9]{2,11}$", var.project_name))
    error_message = "project_name : 3 a 12 caracteres minuscules/chiffres, commencant par une lettre."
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
  description = "Responsable (tag Owner)."
  type        = string

  validation {
    condition     = length(trimspace(var.owner)) > 0
    error_message = "owner ne doit pas etre vide."
  }
}

variable "vpc_cidr" {
  description = "Bloc reseau du VPC (un /16 different par environnement)."
  type        = string
}

variable "az_count" {
  description = "Nombre de zones de disponibilite."
  type        = number
  default     = 2

  validation {
    condition     = var.az_count >= 2 && var.az_count <= 3
    error_message = "az_count doit valoir 2 ou 3."
  }
}

variable "nat_gateway_mode" {
  description = "single (economique) ou one_per_az (haute disponibilite)."
  type        = string
  default     = "single"
}

variable "allowed_ingress_cidrs" {
  description = "CIDR autorises vers l'ALB."
  type        = list(string)
  default     = ["0.0.0.0/0"]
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
  default     = 3
}

variable "instance_profile_name" {
  description = "Profil IAM des instances (Learner Lab : LabInstanceProfile)."
  type        = string
  default     = "LabInstanceProfile"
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
  description = "Retention des sauvegardes RDS (jours)."
  type        = number
  default     = 1
}

variable "protect_resources" {
  description = "true en prod : deletion protection ALB/RDS, snapshot final, bucket jamais vide."
  type        = bool
  default     = false
}
