variable "name_prefix" {
  description = "Préfixe de nommage <projet>-<environnement>."
  type        = string
}

variable "db_subnet_ids" {
  description = "Sous-réseaux privés dédiés à la base (au moins 2 zones)."
  type        = list(string)

  validation {
    condition     = length(var.db_subnet_ids) >= 2
    error_message = "Un DB subnet group RDS exige au moins deux zones."
  }
}

variable "security_group_id" {
  description = "Security Group de la base."
  type        = string
}

variable "engine_version" {
  description = "Version majeure de PostgreSQL."
  type        = string
  default     = "16"
}

variable "db_instance_class" {
  description = "Classe d'instance RDS."
  type        = string
  default     = "db.t3.micro"

  validation {
    condition     = can(regex("^db\\.(t3|t4g)\\.(micro|small|medium)$", var.db_instance_class))
    error_message = "db_instance_class doit être une classe burstable db.t3/db.t4g de micro à medium."
  }
}

variable "allocated_storage" {
  description = "Stockage alloué (Go)."
  type        = number
  default     = 20

  validation {
    condition     = var.allocated_storage >= 20 && var.allocated_storage <= 100
    error_message = "allocated_storage doit être compris entre 20 et 100 Go."
  }
}

variable "db_name" {
  description = "Nom de la base initiale."
  type        = string
  default     = "appdb"

  validation {
    condition     = can(regex("^[a-z][a-z0-9_]{0,62}$", var.db_name))
    error_message = "db_name doit commencer par une lettre minuscule (a-z, 0-9, _)."
  }
}

variable "master_username" {
  description = "Utilisateur administrateur. Le mot de passe est généré et stocké par RDS dans Secrets Manager (jamais dans Git ni dans l'état)."
  type        = string
  default     = "dbadmin"
}

variable "multi_az" {
  description = "Déploiement Multi-AZ (instance de secours synchrone). Recommandé en prod."
  type        = bool
  default     = false
}

variable "backup_retention_period" {
  description = "Rétention des sauvegardes automatiques (jours)."
  type        = number
  default     = 1

  validation {
    condition     = var.backup_retention_period >= 0 && var.backup_retention_period <= 35
    error_message = "backup_retention_period doit être compris entre 0 et 35."
  }
}

variable "deletion_protection" {
  description = "Empêche la suppression de la base (true en prod)."
  type        = bool
  default     = false
}

variable "skip_final_snapshot" {
  description = "Ne pas créer de snapshot final à la destruction (true en dev/test pour un destroy rapide)."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags supplémentaires."
  type        = map(string)
  default     = {}
}

variable "manage_master_user_password" {
  description = "true : Secrets Manager. false : genere par Terraform (Learner Lab)."
  type        = bool
  default     = true
}
