variable "name_prefix" {
  description = "Préfixe de nommage <projet>-<environnement>."
  type        = string

  validation {
    # Les noms d'ALB et de target group sont limités à 32 caractères.
    condition     = length(var.name_prefix) <= 24
    error_message = "name_prefix doit faire 24 caractères maximum (limite AWS de 32 pour les ALB)."
  }
}

variable "vpc_id" {
  description = "VPC du target group."
  type        = string
}

variable "public_subnet_ids" {
  description = "Sous-réseaux publics de l'ALB (au moins 2 zones)."
  type        = list(string)

  validation {
    condition     = length(var.public_subnet_ids) >= 2
    error_message = "Un ALB nécessite au moins deux sous-réseaux dans deux zones."
  }
}

variable "security_group_id" {
  description = "Security Group de l'ALB."
  type        = string
}

variable "app_port" {
  description = "Port des instances cibles."
  type        = number
  default     = 80
}

variable "health_check_path" {
  description = "Chemin HTTP du health check."
  type        = string
  default     = "/"

  validation {
    condition     = startswith(var.health_check_path, "/")
    error_message = "health_check_path doit commencer par '/'."
  }
}

variable "certificate_arn" {
  description = "ARN d'un certificat ACM. S'il est fourni, un listener HTTPS est créé et HTTP redirige vers HTTPS."
  type        = string
  default     = null
}

variable "access_logs_bucket" {
  description = "Nom du bucket S3 pour les journaux d'accès de l'ALB (null pour désactiver)."
  type        = string
  default     = null
}

variable "deletion_protection" {
  description = "Protection contre la suppression de l'ALB (true conseillé en prod)."
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags supplémentaires."
  type        = map(string)
  default     = {}
}
