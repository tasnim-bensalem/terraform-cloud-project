variable "name_prefix" {
  description = "Préfixe de nommage <projet>-<environnement>."
  type        = string
}

variable "bucket_suffix" {
  description = "Suffixe du bucket (le nom final est <name_prefix>-<suffix>-<account_id> pour être unique au niveau mondial)."
  type        = string
  default     = "assets"

  validation {
    condition     = can(regex("^[a-z0-9-]{3,20}$", var.bucket_suffix))
    error_message = "bucket_suffix : 3 à 20 caractères parmi a-z, 0-9 et '-'."
  }
}

variable "force_destroy" {
  description = "Autorise terraform destroy à vider le bucket (true en dev/test, false en prod)."
  type        = bool
  default     = false
}

variable "enable_alb_access_logs" {
  description = "Ajoute la politique autorisant l'ALB à écrire ses journaux sous le préfixe alb/."
  type        = bool
  default     = true
}

variable "logs_expiration_days" {
  description = "Durée de conservation des journaux (préfixe alb/)."
  type        = number
  default     = 30

  validation {
    condition     = var.logs_expiration_days >= 1
    error_message = "logs_expiration_days doit être >= 1."
  }
}

variable "noncurrent_version_expiration_days" {
  description = "Durée de conservation des anciennes versions d'objets."
  type        = number
  default     = 30
}

variable "tags" {
  description = "Tags supplémentaires."
  type        = map(string)
  default     = {}
}
