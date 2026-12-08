resource "aws_iam_role" "ci" {
  name                 = "${var.name}-github-ci"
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
            "repo:${var.github_repository}:ref:refs/heads/${var.github_branch}"
          )
        }
      }
    }]
  })

  tags = var.tags
}

resource "aws_iam_role_policy" "ci_ecr" {
  name = "ecr-image-publishing"
  role = aws_iam_role.ci.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid      = "RegistryAuthentication"
        Effect   = "Allow"
        Action   = ["ecr:GetAuthorizationToken"]
        Resource = "*"
      },
      {
        Sid    = "RepositoryImagePublishing"
        Effect = "Allow"

        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:PutImage",
          "ecr:BatchGetImage",
          "ecr:GetDownloadUrlForLayer",
          "ecr:DescribeImages"
        ]

        Resource = var.ecr_repository_arn
      }
    ]
  })
}
