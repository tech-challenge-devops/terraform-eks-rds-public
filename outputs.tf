output "endpoints" {
  description = "Endereço (host) de cada instância, por serviço"
  value       = { for k, db in aws_db_instance.this : k => db.address }
}

output "database_names" {
  description = "Nome do banco de cada instância, por serviço"
  value       = { for k, db in aws_db_instance.this : k => db.db_name }
}

output "security_group_id" {
  description = "Security Group das instâncias"
  value       = aws_security_group.rds.id
}

output "master_username" {
  description = "Usuário administrador"
  value       = var.master_username
}

output "passwords" {
  description = "Senha de cada instância, por serviço"
  value       = { for k, p in random_password.db : k => p.result }
  sensitive   = true
}

output "database_urls" {
  description = "DATABASE_URL de cada serviço (vai para o Secret do Kubernetes)"
  value = {
    for k, db in aws_db_instance.this :
    k => "postgres://${var.master_username}:${random_password.db[k].result}@${db.address}:${db.port}/${db.db_name}"
  }
  sensitive = true
}

output "resource_ids" {
  description = "ID de recurso (db-XXXX) de cada instância, por serviço. Entra no ARN do rds-db:connect."
  value       = { for k, db in aws_db_instance.this : k => db.resource_id }
}

output "iam_database_authentication" {
  description = "Se o login por token IAM está habilitado"
  value       = var.iam_database_authentication
}
