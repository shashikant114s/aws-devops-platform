
output "secret_arn" {
  description = "ARN of the application secret"
  value       = aws_secretsmanager_secret.application.arn
}

output "secret_name" {
  description = "Name of the application secret"
  value       = aws_secretsmanager_secret.application.name
}

output "application_role_arn" {
  description = "IAM role ARN associated with the application workload"
  value       = aws_iam_role.application.arn
}

output "pod_identity_association_id" {
  description = "Application Pod Identity association ID"
  value       = aws_eks_pod_identity_association.application.association_id
}
