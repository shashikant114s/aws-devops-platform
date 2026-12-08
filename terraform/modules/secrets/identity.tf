resource "aws_iam_role" "application" {
  name = "${var.name}-application"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Action = [
        "sts:AssumeRole",
        "sts:TagSession"
      ]

      Principal = {
        Service = "pods.eks.amazonaws.com"
      }

      Condition = {
        StringEquals = {
          "aws:RequestTag/kubernetes-namespace" = (
            var.application_namespace
          )

          "aws:RequestTag/kubernetes-service-account" = (
            var.service_account_name
          )

          "aws:RequestTag/eks-cluster-name" = (
            var.eks_cluster_name
          )
        }
      }
    }]
  })

  tags = var.tags
}

resource "aws_iam_role_policy" "application_secret" {
  name = "application-secret-read"
  role = aws_iam_role.application.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Action = [
        "secretsmanager:GetSecretValue",
        "secretsmanager:DescribeSecret"
      ]

      Resource = aws_secretsmanager_secret.application.arn
    }]
  })
}

resource "aws_eks_pod_identity_association" "application" {
  cluster_name    = var.eks_cluster_name
  namespace       = var.application_namespace
  service_account = var.service_account_name
  role_arn        = aws_iam_role.application.arn

  tags = var.tags

  depends_on = [
    aws_iam_role_policy.application_secret
  ]
}
