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
