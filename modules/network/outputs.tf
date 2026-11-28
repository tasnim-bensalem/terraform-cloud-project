output "vpc_id" {
  description = "Identifiant du VPC."
  value       = aws_vpc.this.id
}

output "vpc_cidr" {
  description = "Bloc CIDR du VPC."
  value       = aws_vpc.this.cidr_block
}

output "public_subnet_ids" {
  description = "Sous-réseaux publics (ALB, NAT)."
  value       = [for k, s in aws_subnet.this : s.id if local.subnets[k].tier == "public"]
}

output "app_subnet_ids" {
  description = "Sous-réseaux privés applicatifs (instances de l'ASG)."
  value       = [for k, s in aws_subnet.this : s.id if local.subnets[k].tier == "app"]
}

output "db_subnet_ids" {
  description = "Sous-réseaux privés base de données (sans route Internet)."
  value       = [for k, s in aws_subnet.this : s.id if local.subnets[k].tier == "db"]
}

output "nat_public_ips" {
  description = "Adresses IP publiques de sortie (NAT)."
  value       = [for e in aws_eip.nat : e.public_ip]
}
