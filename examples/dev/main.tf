provider "aws" {
  region = "us-east-1"
}

# Em uso real, estes valores vêm de module.vpc e module.eks no terraform-eks-infra.
variable "vpc_id" {
  type = string
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "cluster_security_group_id" {
  type = string
}

module "rds" {
  source = "../.."

  name_prefix                = "cloud-native-eks-dev"
  vpc_id                     = var.vpc_id
  private_subnet_ids         = var.private_subnet_ids
  allowed_security_group_ids = [var.cluster_security_group_id]

  tags = {
    Project     = "togglemaster"
    Environment = "dev"
    ManagedBy   = "terraform"
  }
}

output "endpoints" {
  value = module.rds.endpoints
}
