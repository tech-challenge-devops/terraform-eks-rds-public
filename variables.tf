variable "name_prefix" {
  description = "Prefixo dos recursos (ex.: nome do cluster)"
  type        = string
}

variable "vpc_id" {
  description = "VPC onde as instâncias ficam"
  type        = string
}

variable "private_subnet_ids" {
  description = "Subnets privadas para o DB subnet group (mínimo 2 AZs)"
  type        = list(string)

  validation {
    condition     = length(var.private_subnet_ids) >= 2
    error_message = "O RDS exige subnets em pelo menos 2 Availability Zones."
  }
}

variable "allowed_security_group_ids" {
  description = "Security Groups liberados na porta 5432 (ex.: o SG do cluster EKS, usado pelos nós)"
  type        = list(string)
  default     = []
}

variable "databases" {
  description = "Uma instância independente por serviço: chave = serviço, valor = nome do banco"
  type        = map(string)
  default = {
    auth      = "auth_db"
    flag      = "flags_db"
    targeting = "targeting_db"
  }
}

variable "instance_class" {
  description = "Classe da instância"
  type        = string
  default     = "db.t3.micro"
}

variable "engine_version" {
  description = "Versão do PostgreSQL (só a major usa a minor mais recente)"
  type        = string
  default     = "16"
}

variable "allocated_storage" {
  description = "Armazenamento em GB"
  type        = number
  default     = 20
}

variable "master_username" {
  description = "Usuário administrador de cada instância"
  type        = string
  default     = "togglemaster"
}

variable "multi_az" {
  description = "Réplica em outra AZ (mais caro; recomendado em produção)"
  type        = bool
  default     = false
}

variable "backup_retention_period" {
  description = "Dias de backup automático"
  type        = number
  default     = 1
}

variable "skip_final_snapshot" {
  description = "Não tira snapshot ao destruir (true para ambiente de estudo)"
  type        = bool
  default     = true
}

variable "deletion_protection" {
  description = "Bloqueia a exclusão da instância"
  type        = bool
  default     = false
}

variable "tags" {
  description = "Tags aplicadas a todos os recursos"
  type        = map(string)
  default     = {}
}

variable "iam_database_authentication" {
  description = "Habilita o login por token IAM nas instâncias (além da senha). O usuário do banco ainda precisa de GRANT rds_iam."
  type        = bool
  default     = true
}
