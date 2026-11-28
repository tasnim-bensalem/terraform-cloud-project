variable "name_prefix" {
  description = "Préfixe de nommage <projet>-<environnement>."
  type        = string
}

variable "project_name" {
  description = "Nom du projet (affiché par l'application de démo)."
  type        = string
}

variable "environment" {
  description = "Environnement (affiché par l'application de démo)."
  type        = string
}

variable "app_subnet_ids" {
  description = "Sous-réseaux privés applicatifs (au moins 2 zones)."
  type        = list(string)

  validation {
    condition     = length(var.app_subnet_ids) >= 2
    error_message = "L'ASG doit couvrir au moins deux sous-réseaux (deux zones)."
  }
}

variable "security_group_id" {
  description = "Security Group des instances."
  type        = string
}

variable "instance_profile_name" {
  description = "Instance profile IAM des instances."
  type        = string
}

variable "target_group_arns" {
  description = "Target groups dans lesquels enregistrer les instances."
  type        = list(string)
}

variable "instance_type" {
  description = "Type d'instance EC2."
  type        = string
  default     = "t3.micro"

  validation {
    condition     = can(regex("^(t3|t3a)\\.(nano|micro|small|medium)$", var.instance_type))
    error_message = "instance_type doit être un t3/t3a de nano à medium (maîtrise des coûts, AMI x86_64)."
  }
}

variable "ami_ssm_parameter" {
  description = "Paramètre SSM public donnant l'AMI Amazon Linux 2023 la plus récente."
  type        = string
  default     = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

variable "min_size" {
  description = "Nombre minimal d'instances."
  type        = number
  default     = 2

  validation {
    condition     = var.min_size >= 1
    error_message = "min_size doit être supérieur ou égal à 1."
  }
}

variable "max_size" {
  description = "Nombre maximal d'instances."
  type        = number
  default     = 4

  validation {
    condition     = var.max_size >= var.min_size && var.max_size <= 10
    error_message = "max_size doit être >= min_size et <= 10."
  }
}

variable "desired_capacity" {
  description = "Capacité souhaitée initiale (null = min_size)."
  type        = number
  default     = null
}

variable "cpu_target_value" {
  description = "Cible d'utilisation CPU moyenne (%) de la politique de scaling."
  type        = number
  default     = 60

  validation {
    condition     = var.cpu_target_value >= 10 && var.cpu_target_value <= 90
    error_message = "cpu_target_value doit être compris entre 10 et 90."
  }
}

variable "root_volume_size" {
  description = "Taille du volume racine (Go)."
  type        = number
  default     = 8
}

variable "tags" {
  description = "Tags supplémentaires."
  type        = map(string)
  default     = {}
}
