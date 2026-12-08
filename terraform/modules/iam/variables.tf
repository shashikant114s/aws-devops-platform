variable "name" {
  description = "Name prefix for IAM resources"
  type        = string
}

variable "github_repository" {
  description = "GitHub repository in owner/repository format"
  type        = string

  validation {
    condition = can(regex(
      "^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$",
      var.github_repository
    ))

    error_message = "GitHub repository must use owner/repository format."
  }
}

variable "github_branch" {
  description = "Branch authorized to publish images"
  type        = string
  default     = "main"
}

variable "github_environment" {
  description = "GitHub environment authorized for deployment"
  type        = string
  default     = "production"
}

variable "existing_oidc_provider_arn" {
  description = "Existing GitHub OIDC provider ARN, if available"
  type        = string
  default     = null
}

variable "ecr_repository_arn" {
  description = "ARN of the application ECR repository"
  type        = string
}

variable "eks_cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
}

variable "eks_cluster_arn" {
  description = "ARN of the EKS cluster"
  type        = string
}

variable "application_namespace" {
  description = "Kubernetes namespace authorized for deployment"
  type        = string
  default     = "sample-api"

  validation {
    condition = (
      length(var.application_namespace) <= 63 &&
      can(regex(
        "^[a-z0-9]([-a-z0-9]*[a-z0-9])?$",
        var.application_namespace
      ))
    )

    error_message = "Application namespace must be a valid Kubernetes namespace."
  }
}

variable "tags" {
  description = "Additional resource tags"
  type        = map(string)
  default     = {}
}
