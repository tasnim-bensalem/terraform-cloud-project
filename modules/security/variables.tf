variable "name_prefix" {
  description = "Préfixe <projet>-<environnement>."
  type        = string
}
variable "vpc_id" {
  description = "VPC des Security Groups."
  type        = string
}
variable "allowed_ingress_cidrs" {
  description = "CIDR autorisés vers l'ALB."
  type        = list(string)
  default     = ["0.0.0.0/0"]
  validation {
    condition     = alltrue([for c in var.allowed_ingress_cidrs : can(cidrhost(c, 0))])
    error_message = "Chaque valeur doit être un CIDR IPv4 valide."
  }
}
variable "app_port" {
  description = "Port de l'application."
  type        = number
  default     = 80
}
variable "db_port" {
  description = "Port PostgreSQL."
  type        = number
  default     = 5432
}
variable "tags" {
  type    = map(string)
  default = {}
}
