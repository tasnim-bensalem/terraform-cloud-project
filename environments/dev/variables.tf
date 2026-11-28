variable "aws_region" {
  type    = string
  default = "us-east-1"
  validation {
    condition     = contains(["us-east-1", "us-west-2"], var.aws_region)
    error_message = "Le Learner Lab n'autorise que us-east-1 ou us-west-2."
  }
}
variable "project_name" {
  type    = string
  default = "cloud5"
}
variable "environment" {
  type = string
  validation {
    condition     = contains(["dev", "test", "prod"], var.environment)
    error_message = "environment doit valoir dev, test ou prod."
  }
}
variable "owner" {
  type = string
}
variable "vpc_cidr" {
  type    = string
  default = "10.20.0.0/16"
}
variable "az_count" {
  type    = number
  default = 2
}
variable "nat_gateway_mode" {
  type    = string
  default = "single"
}

variable "allowed_ingress_cidrs" {
  type    = list(string)
  default = ["0.0.0.0/0"]
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}
variable "min_size" {
  type    = number
  default = 2
}
variable "max_size" {
  type    = number
  default = 3
}
variable "instance_profile_name" {
  description = "Learner Lab : profil fourni, creation de roles interdite."
  type        = string
  default     = "LabInstanceProfile"
}

variable "db_instance_class" {
  type    = string
  default = "db.t3.micro"
}
