resource "aws_db_subnet_group" "this" {
  name       = "${var.name_prefix}-rds"
  subnet_ids = var.private_subnet_ids

  tags = merge(local.tags, {
    Name = "${var.name_prefix}-rds"
  })
}

resource "aws_security_group" "rds" {
  name        = "${var.name_prefix}-rds"
  description = "Acesso ao PostgreSQL a partir do cluster EKS"
  vpc_id      = var.vpc_id

  tags = merge(local.tags, { Name = "${var.name_prefix}-rds" })
}

resource "aws_vpc_security_group_ingress_rule" "postgres" {
  for_each = toset(var.allowed_security_group_ids)

  security_group_id            = aws_security_group.rds.id
  referenced_security_group_id = each.value
  ip_protocol                  = "tcp"
  from_port                    = 5432
  to_port                      = 5432
  description                  = "PostgreSQL a partir de ${each.value}"
}

resource "random_password" "db" {
  for_each = var.databases

  length  = 24
  special = false # evita caracteres que quebram a DATABASE_URL
}

resource "aws_db_instance" "this" {
  for_each = var.databases

  identifier     = "${var.name_prefix}-${each.key}"
  engine         = "postgres"
  engine_version = var.engine_version
  instance_class = var.instance_class

  allocated_storage = var.allocated_storage
  storage_type      = "gp3"
  storage_encrypted = true

  db_name  = each.value
  username = var.master_username
  password = random_password.db[each.key].result
  port     = 5432

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [aws_security_group.rds.id]
  publicly_accessible    = false

  # Login por token IAM (aws rds generate-db-auth-token): quem tem a permissão
  # rds-db:connect entra sem senha. O usuário do banco precisa de GRANT rds_iam.
  iam_database_authentication_enabled = var.iam_database_authentication
  multi_az                            = var.multi_az

  auto_minor_version_upgrade = true
  backup_retention_period    = var.backup_retention_period
  skip_final_snapshot        = var.skip_final_snapshot
  final_snapshot_identifier  = var.skip_final_snapshot ? null : "${var.name_prefix}-${each.key}-final"
  deletion_protection        = var.deletion_protection
  apply_immediately          = true

  tags = merge(local.tags, { Name = "${var.name_prefix}-${each.key}", Service = "${each.key}-service" })
}
