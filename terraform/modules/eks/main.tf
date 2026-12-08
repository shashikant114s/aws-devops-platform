resource "aws_eks_cluster" "this" {
  name     = var.cluster_name
  version  = var.kubernetes_version
  role_arn = aws_iam_role.cluster.arn

  bootstrap_self_managed_addons = false

  access_config {
    authentication_mode                         = "API"
    bootstrap_cluster_creator_admin_permissions = false
  }

  vpc_config {
    subnet_ids = var.private_subnet_ids

    endpoint_private_access = true
    endpoint_public_access  = var.endpoint_public_access

    public_access_cidrs = (
      var.endpoint_public_access
      ? var.public_access_cidrs
      : null
    )
  }

  enabled_cluster_log_types = [
    "api",
    "audit",
    "authenticator",
    "controllerManager",
    "scheduler"
  ]

  upgrade_policy {
    support_type = "STANDARD"
  }

  lifecycle {
    prevent_destroy = true
    precondition {
      condition = (
        !var.endpoint_public_access ||
        length(var.public_access_cidrs) > 0
      )

      error_message = "Public API access requires approved CIDR ranges."
    }

    precondition {
      condition     = length(var.admin_principal_arns) > 0
      error_message = "At least one authorized cluster administrator is required."
    }
  }

  tags = var.tags

  depends_on = [
    aws_iam_role_policy_attachment.cluster,
    aws_cloudwatch_log_group.cluster
  ]
}
