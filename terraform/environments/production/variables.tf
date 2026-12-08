variable "aws_region" {
  description = "AWS region for infrastructure deployment"
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "Project name"
  type        = string
  default     = "aws-devops-platform"
}

variable "environment" {
  description = "Infrastructure environment"
  type        = string
  default     = "production"
}

variable "vpc_cidr" {
  description = "IPv4 CIDR block for the production VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "subnets" {
  description = "Public and private subnet configuration"

  type = map(object({
    public_cidr  = string
    private_cidr = string
  }))
}

variable "enable_flow_logs" {
  description = "Enable VPC Flow Logs"
  type        = bool
  default     = true
}

variable "flow_log_retention_days" {
  description = "VPC Flow Logs retention in days"
  type        = number
  default     = 30
}

variable "ecr_max_image_count" {
  description = "Maximum number of images retained in ECR"
  type        = number
  default     = 50
}

variable "ecr_untagged_image_retention_days" {
  description = "Retention period for untagged ECR images"
  type        = number
  default     = 7
}

variable "kubernetes_version" {
  description = "Kubernetes version for production EKS"
  type        = string
  default     = "1.34"
}

variable "eks_instance_types" {
  description = "EC2 instance types for EKS worker nodes"
  type        = list(string)
  default     = ["t3.large"]
}

variable "eks_node_scaling" {
  description = "Production EKS node scaling configuration"

  type = object({
    min_size     = number
    desired_size = number
    max_size     = number
  })

  default = {
    min_size     = 2
    desired_size = 2
    max_size     = 4
  }
}

variable "eks_node_disk_size" {
  description = "Worker node root volume size in GiB"
  type        = number
  default     = 30
}

variable "eks_endpoint_public_access" {
  description = "Enable public Kubernetes API access"
  type        = bool
  default     = false
}

variable "eks_public_access_cidrs" {
  description = "Approved CIDRs for public API access"
  type        = list(string)
  default     = []
}

variable "eks_admin_principal_arns" {
  description = "Authorized EKS administrator IAM principal ARNs"
  type        = set(string)
}

variable "eks_log_retention_days" {
  description = "Control plane log retention in days"
  type        = number
  default     = 30
}

variable "github_repository" {
  description = "GitHub repository authorized for CI/CD"
  type        = string
}

variable "github_branch" {
  description = "Branch authorized to publish application images"
  type        = string
  default     = "main"
}

variable "github_environment" {
  description = "GitHub environment authorized for deployment"
  type        = string
  default     = "production"
}

variable "existing_github_oidc_provider_arn" {
  description = "Existing GitHub OIDC provider ARN"
  type        = string
  default     = null
}

variable "application_namespace" {
  description = "Kubernetes application namespace"
  type        = string
  default     = "sample-api"
}

variable "application_service_account" {
  description = "Kubernetes application service account"
  type        = string
  default     = "sample-api"
}

variable "secret_recovery_window_days" {
  description = "Application secret recovery period"
  type        = number
  default     = 30
}
