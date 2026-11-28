variable "name_prefix" {
  description = "Préfixe de nommage <projet>-<environnement>."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]{3,32}$", var.name_prefix))
    error_message = "name_prefix doit contenir 3 à 32 caractères parmi a-z, 0-9 et '-'."
  }
}

variable "vpc_cidr" {
  description = "Bloc CIDR du VPC (un /16 est attendu, ex. 10.20.0.0/16)."
  type        = string

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0)) && tonumber(split("/", var.vpc_cidr)[1]) <= 16
    error_message = "vpc_cidr doit être un CIDR IPv4 valide de taille /16 ou plus grand."
  }
}

variable "availability_zones" {
  description = "Liste des zones de disponibilité utilisées (au moins 2)."
  type        = list(string)

  validation {
    condition     = length(var.availability_zones) >= 2
    error_message = "Au moins deux zones de disponibilité sont nécessaires pour la haute disponibilité."
  }
}

variable "nat_gateway_mode" {
  description = "Stratégie de sortie Internet des sous-réseaux privés : 'single' (une NAT, économique) ou 'one_per_az' (une NAT par zone, hautement disponible)."
  type        = string
  default     = "single"

  validation {
    condition     = contains(["single", "one_per_az"], var.nat_gateway_mode)
    error_message = "nat_gateway_mode doit valoir 'single' ou 'one_per_az'."
  }
}

variable "tags" {
  description = "Tags supplémentaires appliqués aux ressources du module."
  type        = map(string)
  default     = {}
}
