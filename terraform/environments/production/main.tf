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
