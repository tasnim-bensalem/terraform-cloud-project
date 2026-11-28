output "alb_security_group_id" {
  description = "Security Group de l'ALB."
  value       = aws_security_group.alb.id
}

output "app_security_group_id" {
  description = "Security Group des instances applicatives."
  value       = aws_security_group.app.id
}

output "db_security_group_id" {
  description = "Security Group de la base RDS."
  value       = aws_security_group.db.id
}

output "app_instance_profile_name" {
  description = "Instance profile IAM à associer au Launch Template."
  value       = aws_iam_instance_profile.app.name
}

output "app_role_arn" {
  description = "ARN du rôle IAM des instances."
  value       = aws_iam_role.app.arn
}
