
mock_provider "aws" {
  mock_resource "aws_secretsmanager_secret" {
    override_during = plan

    defaults = {
      arn = "arn:aws:secretsmanager:ap-south-1:123456789012:secret:test-platform/application-AbCdEf"
    }
  }
}

variables {
  name                    = "test-platform"
  eks_cluster_name        = "test-eks"
  application_namespace   = "sample-api"
  service_account_name    = "sample-api"
  recovery_window_in_days = 30
}

run "verify_secret_configuration" {
  command = plan

  assert {
    condition = (
      aws_secretsmanager_secret.application.name
      == "test-platform/application"
    )

    error_message = "Application secret name is incorrect."
  }

  assert {
    condition = (
      aws_secretsmanager_secret.application.recovery_window_in_days
      == 30
    )

    error_message = "Secret recovery period must be 30 days."
  }
}

run "verify_workload_identity" {
  command = plan

  assert {
    condition = (
      aws_eks_pod_identity_association.application.namespace
      == var.application_namespace
    )

    error_message = "Pod Identity namespace is incorrect."
  }

  assert {
    condition = (
      aws_eks_pod_identity_association.application.service_account
      == var.service_account_name
    )

    error_message = "Pod Identity service account is incorrect."
  }

  assert {
    condition = (
      jsondecode(aws_iam_role.application.assume_role_policy)
      .Statement[0].Principal.Service == "pods.eks.amazonaws.com"
    )

    error_message = "Application role must trust EKS Pod Identity."
  }
}

run "verify_secret_read_actions" {
  command = plan

  assert {
    condition = (
      toset(
        jsondecode(aws_iam_role_policy.application_secret.policy)
        .Statement[0].Action
        ) == toset([
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
      ])
    )

    error_message = "Application permissions must be limited to secret reads."
  }
}

run "verify_secret_resource_scope" {
  command = plan

  assert {
    condition = (
      jsondecode(aws_iam_role_policy.application_secret.policy)
      .Statement[0].Resource
      == aws_secretsmanager_secret.application.arn
    )

    error_message = "Application permissions must target only its own secret."
  }
}

run "reject_invalid_recovery_window" {
  command = plan

  variables {
    recovery_window_in_days = 0
  }

  expect_failures = [
    var.recovery_window_in_days
  ]
}
