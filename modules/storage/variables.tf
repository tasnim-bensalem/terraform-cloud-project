variable "name_prefix" {
  description = "Prefixe de nommage <projet>-<environnement>."
  type        = string
}

variable "bucket_suffix" {
  description = "Suffixe du bucket. Nom final : <name_prefix>-<suffix>-<account_id>."
  type        = string
  default     = "assets"

  validation {
    condition     = can(regex("^[a-z0-9-]{3,20}$", var.bucket_suffix))
    error_message = "bucket_suffix : 3 a 20 caracteres parmi a-z, 0-9 et '-'."
  }
}

variable "force_destroy" {
  description = "Autorise destroy a vider le bucket. true en dev/test, false en prod."
  type        = bool
  default     = false
}

variable "transition_to_ia_days" {
  description = "Jours avant passage des sauvegardes en STANDARD_IA."
  type        = number
  default     = 30

  validation {
    condition     = var.transition_to_ia_days >= 30
    error_message = "S3 impose au moins 30 jours avant STANDARD_IA."
  }
}

variable "logs_expiration_days" {
  description = "Duree de conservation des objets sous logs/."
  type        = number
  default     = 30
}

variable "noncurrent_version_expiration_days" {
  description = "Duree de conservation des anciennes versions."
  type        = number
  default     = 30
}

variable "tags" {
  description = "Tags supplementaires."
  type        = map(string)
  default     = {}
}
