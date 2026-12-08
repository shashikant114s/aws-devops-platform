mock_provider "aws" {
  mock_data "aws_partition" {
    defaults = {
      partition = "aws"
    }
  }
}

variables {
  name = "test-platform"

  github_repository  = "example/aws-devops-platform"
  github_branch      = "main"
  github_environment = "production"

  existing_oidc_provider_arn = "arn:aws:iam::123456789012:oidc-provider/token.actions.githubusercontent.com"

  ecr_repository_arn = "arn:aws:ecr:ap-south-1:123456789012:repository/test"

  eks_cluster_name = "test-eks"
  eks_cluster_arn  = "arn:aws:eks:ap-south-1:123456789012:cluster/test-eks"

  application_namespace = "sample-api"
}

run "verify_ci_trust_policy" {
  command = plan

  assert {
    condition = (
      jsondecode(aws_iam_role.ci.assume_role_policy)
      .Statement[0].Condition.StringEquals[
        "token.actions.githubusercontent.com:sub"
      ] == "repo:example/aws-devops-platform:ref:refs/heads/main"
    )

    error_message = "CI trust must be restricted to the configured repository and branch."
  }

  assert {
    condition = (
      jsondecode(aws_iam_role.ci.assume_role_policy)
      .Statement[0].Condition.StringEquals[
        "token.actions.githubusercontent.com:aud"
      ] == "sts.amazonaws.com"
    )

    error_message = "OIDC audience must be AWS STS."
  }

  assert {
    condition = (
      jsondecode(aws_iam_role_policy.ci_ecr.policy)
      .Statement[1].Resource == var.ecr_repository_arn
    )

    error_message = "Image publishing permissions must be repository scoped."
  }
}

run "verify_cd_permissions" {
  command = plan

  assert {
    condition = (
      jsondecode(aws_iam_role.cd.assume_role_policy)
      .Statement[0].Condition.StringEquals[
        "token.actions.githubusercontent.com:sub"
      ] == "repo:example/aws-devops-platform:environment:production"
    )

    error_message = "CD trust must be restricted to the production environment."
  }

  assert {
    condition = (
      aws_eks_access_policy_association.cd.access_scope[0].type
      == "namespace"
    )

    error_message = "Deployment access must be namespace scoped."
  }

  assert {
    condition = contains(
      aws_eks_access_policy_association.cd.access_scope[0].namespaces,
      var.application_namespace
    )

    error_message = "Deployment access must target the application namespace."
  }

  assert {
    condition = (
      jsondecode(aws_iam_role_policy.cd_eks.policy)
      .Statement[0].Resource == var.eks_cluster_arn
    )

    error_message = "Cluster discovery must be restricted to the target cluster."
  }
}

run "verify_existing_oidc_provider_reuse" {
  command = plan

  assert {
    condition     = length(aws_iam_openid_connect_provider.github) == 0
    error_message = "An existing OIDC provider must be reused."
  }
}

run "verify_new_oidc_provider" {
  command = plan

  variables {
    existing_oidc_provider_arn = null
  }

  assert {
    condition     = length(aws_iam_openid_connect_provider.github) == 1
    error_message = "An OIDC provider must be configured when none is supplied."
  }
}

run "reject_invalid_repository" {
  command = plan

  variables {
    github_repository = "*/*"
  }

  expect_failures = [
    var.github_repository
  ]
}
