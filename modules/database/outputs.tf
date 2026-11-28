output "db_endpoint" { value = aws_db_instance.this.endpoint }
output "db_address" { value = aws_db_instance.this.address }
output "db_port" { value = aws_db_instance.this.port }
output "db_name" { value = aws_db_instance.this.db_name }
output "db_username" { value = aws_db_instance.this.username }
output "master_user_secret_arn" {
  value = var.manage_master_user_password ? aws_db_instance.this.master_user_secret[0].secret_arn : null
}
output "master_password" {
  value     = var.manage_master_user_password ? null : random_password.master[0].result
  sensitive = true
}
