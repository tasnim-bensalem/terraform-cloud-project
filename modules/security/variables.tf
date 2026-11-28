variable "name_prefix" {
  description = "Préfixe de nommage <projet>-<environnement>."
  type        = string
}

variable "vpc_id" {
  description = "VPC dans lequel créer les Security Groups."
  type        = string
}

variable "allowed_ingress_cidrs" {
  description = "CIDR autorisés à joindre l'ALB en HTTP/HTTPS (Internet par défaut)."
  type        = list(string)
  default     = ["0.0.0.0/0"]

  validation {
    condition     = alltrue([for c in var.allowed_ingress_cidrs : can(cidrhost(c, 0))])
    error_message = "Chaque valeur de allowed_ingress_cidrs doit être un CIDR IPv4 valide."
  }
}

variable "app_port" {
  description = "Port d'écoute de l'application sur les instances."
  type        = number
  default     = 80

  validation {
    condition     = var.app_port > 0 && var.app_port < 65536
    error_message = "app_port doit être compris entre 1 et 65535."
  }
}

variable "db_port" {
  description = "Port de la base de données (5432 pour PostgreSQL)."
  type        = number
  default     = 5432
}

variable "assets_bucket_arn" {
  description = "ARN du bucket S3 applicatif auquel les instances ont accès (préfixe app/ uniquement)."
  type        = string
}

variable "tags" {
  description = "Tags supplémentaires."
  type        = map(string)
  default     = {}
}
