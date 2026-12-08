locals {
  name = "${var.project_name}-${var.environment}"
}

module "vpc" {
  source = "../../modules/vpc"

  name     = local.name
  vpc_cidr = var.vpc_cidr
  subnets  = var.subnets

  enable_flow_logs        = var.enable_flow_logs
  flow_log_retention_days = var.flow_log_retention_days

  tags = {
    Component = "networking"
  }
}

module "ecr" {
  source = "../../modules/ecr"

  repository_name = local.name

  max_image_count = var.ecr_max_image_count

  untagged_image_retention_days = (
    var.ecr_untagged_image_retention_days
  )

  tags = {
    Component = "container-registry"
  }
}

module "eks" {
  source = "../../modules/eks"

  cluster_name       = local.name
  kubernetes_version = var.kubernetes_version

  private_subnet_ids = module.vpc.private_subnet_ids
  ecr_repository_arn = module.ecr.repository_arn

  instance_types = var.eks_instance_types
  node_scaling   = var.eks_node_scaling
  node_disk_size = var.eks_node_disk_size

  endpoint_public_access = var.eks_endpoint_public_access
  public_access_cidrs    = var.eks_public_access_cidrs

  admin_principal_arns = var.eks_admin_principal_arns
  log_retention_days   = var.eks_log_retention_days

  tags = {
    Component = "kubernetes"
  }

  depends_on = [
    module.vpc
  ]
}
module "iam" {
  source = "../../modules/iam"

  name = local.name

  github_repository  = var.github_repository
  github_branch      = var.github_branch
  github_environment = var.github_environment

  existing_oidc_provider_arn = (
    var.existing_github_oidc_provider_arn
  )

  ecr_repository_arn = module.ecr.repository_arn

  eks_cluster_name = module.eks.cluster_name
  eks_cluster_arn  = module.eks.cluster_arn

  application_namespace = var.application_namespace

  tags = {
    Component = "cicd-identity"
  }

  depends_on = [
    module.eks
  ]
}

module "secrets" {
  source = "../../modules/secrets"

  name = local.name

  eks_cluster_name = module.eks.cluster_name

  application_namespace = var.application_namespace
  service_account_name  = var.application_service_account

  recovery_window_in_days = var.secret_recovery_window_days

  tags = {
    Component = "secrets-management"
  }

  depends_on = [
    module.eks
  ]
}
