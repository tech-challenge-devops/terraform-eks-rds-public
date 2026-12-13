# terraform-eks-rds

Módulo Terraform que cria as instâncias **Amazon RDS for PostgreSQL** do
ToggleMaster: uma instância independente por serviço (`auth-service`,
`flag-service` e `targeting-service`), em subnets privadas, acessíveis só a
partir dos Security Groups informados (o do cluster EKS).

Consumido pelo [`terraform-eks-infra`](https://github.com/tech-challenge-devops/terraform-eks-infra-public).

## Uso

```hcl
module "rds" {
  source = "git::https://github.com/tech-challenge-devops/terraform-eks-rds-public.git?ref=v1.0.0"

  name_prefix                = var.cluster_name
  vpc_id                     = module.vpc.vpc_id
  private_subnet_ids         = module.vpc.private_subnet_ids
  allowed_security_group_ids = [module.eks.cluster_security_group_id]

  tags = local.common_tags
}
```

O Managed Node Group do `terraform-eks-cluster` não usa launch template, então
os nós recebem o Security Group do cluster (`cluster_security_group_id`): é ele
que precisa ser liberado na porta 5432.

## Variáveis

| Nome | Padrão | Descrição |
| --- | --- | --- |
| `name_prefix` | — | Prefixo dos recursos |
| `vpc_id` | — | VPC das instâncias |
| `private_subnet_ids` | — | Subnets privadas (mínimo 2 AZs) |
| `allowed_security_group_ids` | `[]` | SGs liberados na porta 5432 |
| `databases` | `auth/flag/targeting` | Mapa `serviço => nome do banco` |
| `instance_class` | `db.t3.micro` | Classe da instância |
| `engine_version` | `16` | Versão do PostgreSQL |
| `allocated_storage` | `20` | GB |
| `master_username` | `togglemaster` | Usuário administrador |
| `multi_az` | `false` | Réplica em outra AZ |
| `backup_retention_period` | `1` | Dias de backup |
| `skip_final_snapshot` | `true` | Sem snapshot ao destruir |
| `deletion_protection` | `false` | Bloqueia exclusão |
| `tags` | `{}` | Tags dos recursos |

## Outputs

| Nome | Descrição |
| --- | --- |
| `endpoints` | Mapa `serviço => host` |
| `database_names` | Mapa `serviço => banco` |
| `security_group_id` | SG das instâncias |
| `master_username` | Usuário |
| `passwords` | Senhas (sensível) |
| `resource_ids` | ID de recurso (`db-XXXX`) de cada instância, usado no ARN do `rds-db:connect` |
| `database_urls` | `DATABASE_URL` de cada serviço (sensível) |

```bash
terraform output -json database_urls
```

## Login por IAM (sem senha)

Com `iam_database_authentication = true` (padrão) as instâncias aceitam também **token IAM**:

```bash
TOKEN=$(aws rds generate-db-auth-token --hostname <host> --port 5432 --region us-east-1 --username <usuario>)
PGPASSWORD="$TOKEN" psql "host=<host> port=5432 dbname=<banco> user=<usuario> sslmode=require"
```

Quem faz o login precisa da permissão `rds-db:connect` no ARN
`arn:aws:rds-db:<região>:<conta>:dbuser:<resource_id>/<usuario>` e o usuário precisa existir no banco com
`GRANT rds_iam TO <usuario>` (o módulo não cria usuários dentro do banco). O token vale 15 minutos para
abrir a conexão e a conexão exige SSL. As instâncias continuam privadas: só o Security Group do cluster alcança a porta 5432.

## Atenção

- **As tabelas não são criadas automaticamente.** Os serviços não criam o
  próprio esquema e o RDS fica em subnet privada: rode o `db/init.sql` de cada
  serviço por um `Job` do Kubernetes (imagem `postgres:16`) dentro do cluster.
- **As senhas ficam no state do Terraform.** Use o backend remoto S3
  criptografado criado pelo `terraform-eks-bootstrap`; nunca versione o state.
- Os padrões (`db.t3.micro`, sem Multi-AZ, sem snapshot final) são pensados para
  ambiente de estudo. Em produção use `multi_az = true`,
  `skip_final_snapshot = false` e `deletion_protection = true`.

## Tags e custos

Todo recurso que aceita tag recebe, além das tags de `var.tags`:

| Tag | Valor neste módulo |
| --- | --- |
| `Module` | `terraform-eks-rds` (de qual repositório o recurso vem) |
| `Component` | `database` (agrupa o custo por tipo de componente) |
| `Name` | `<name_prefix>-auth`, `-flag`, `-targeting`; tag extra `Service` |

`Project`, `Environment`, `Application` e `CostCenter` vêm de `var.tags`:
o `terraform-eks-infra` passa as mesmas tags a todos os módulos. No Cost
Explorer, ative essas tags em *Billing → Cost allocation tags* e filtre ou
agrupe por elas (as tags demoram até 24 horas para aparecer).
