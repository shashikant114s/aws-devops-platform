resource "aws_iam_role" "cd" {
  name                 = "${var.name}-github-cd"
  max_session_duration = 3600

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"
      Action = "sts:AssumeRoleWithWebIdentity"

      Principal = {
        Federated = local.github_oidc_provider_arn
      }

      Condition = {
        StringEquals = {
          "${local.github_oidc_host}:aud" = "sts.amazonaws.com"

          "${local.github_oidc_host}:sub" = (
            "repo:${var.github_repository}:environment:${var.github_environment}"
          )
        }
      }
    }]
  })

  tags = var.tags
}

resource "aws_iam_role_policy" "cd_eks" {
  name = "eks-cluster-discovery"
  role = aws_iam_role.cd.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect   = "Allow"
      Action   = ["eks:DescribeCluster"]
      Resource = var.eks_cluster_arn
    }]
  })
}

resource "aws_eks_access_entry" "cd" {
  cluster_name  = var.eks_cluster_name
  principal_arn = aws_iam_role.cd.arn
  type          = "STANDARD"

  tags = var.tags
}

resource "aws_eks_access_policy_association" "cd" {
  cluster_name  = var.eks_cluster_name
  principal_arn = aws_eks_access_entry.cd.principal_arn

  policy_arn = "arn:${data.aws_partition.current.partition}:eks::aws:cluster-access-policy/AmazonEKSEditPolicy"

  access_scope {
    type = "namespace"

    namespaces = [
      var.application_namespace
    ]
  }
}
