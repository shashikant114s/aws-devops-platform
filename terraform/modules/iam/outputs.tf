output "github_oidc_provider_arn" {
  description = "GitHub Actions OIDC provider ARN"
  value       = local.github_oidc_provider_arn
}

output "ci_role_arn" {
  description = "GitHub Actions image publishing role ARN"
  value       = aws_iam_role.ci.arn
}

output "cd_role_arn" {
  description = "GitHub Actions deployment role ARN"
  value       = aws_iam_role.cd.arn
}

output "application_namespace" {
  description = "Namespace authorized for application deployment"
  value       = var.application_namespace
}
