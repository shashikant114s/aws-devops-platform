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
