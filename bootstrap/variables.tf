variable "aws_region" {
  description = "Région du bucket d'état. Le Learner Lab n'autorise que us-east-1 et us-west-2."
  type        = string
  default     = "us-east-1"

  validation {
    condition     = contains(["us-east-1", "us-west-2"], var.aws_region)
    error_message = "Le Learner Lab n'autorise que us-east-1 ou us-west-2."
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

variable "owner" {
  description = "Tag Owner (ex. le binôme)."
  type        = string

  validation {
    condition     = length(trimspace(var.owner)) > 0
    error_message = "owner ne doit pas être vide."
  }
}
