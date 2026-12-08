variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
}

variable "kubernetes_version" {
  description = "Kubernetes version for the EKS cluster"
  type        = string
}

variable "private_subnet_ids" {
  description = "Private subnet IDs for EKS"
  type        = list(string)

  validation {
    condition     = length(var.private_subnet_ids) >= 2
    error_message = "At least two private subnets are required."
  }
}

variable "ecr_repository_arn" {
  description = "ARN of the ECR repository used by worker nodes"
  type        = string
}

variable "instance_types" {
  description = "EC2 instance types for managed worker nodes"
  type        = list(string)
  default     = ["t3.large"]
}

variable "node_scaling" {
  description = "Managed node group scaling configuration"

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

  validation {
    condition = (
      var.node_scaling.min_size >= 2 &&
      var.node_scaling.min_size <= var.node_scaling.desired_size &&
      var.node_scaling.desired_size <= var.node_scaling.max_size &&
      alltrue([
        for size in values(var.node_scaling) :
        floor(size) == size
      ])
    )

    error_message = "Node sizes must be integers and satisfy 2 <= min <= desired <= max."
  }
}

variable "node_disk_size" {
  description = "Worker node root volume size in GiB"
  type        = number
  default     = 30
}

variable "endpoint_public_access" {
  description = "Whether the Kubernetes API has a public endpoint"
  type        = bool
  default     = false
}

variable "public_access_cidrs" {
  description = "Approved CIDR ranges for public API access"
  type        = list(string)
  default     = []

  validation {
    condition = alltrue([
      for cidr in var.public_access_cidrs :
      can(cidrnetmask(cidr)) && cidr != "0.0.0.0/0"
    ])

    error_message = "Public endpoint CIDRs must be valid restricted IPv4 ranges."
  }
}

variable "admin_principal_arns" {
  description = "IAM principals authorized to administer the cluster"
  type        = set(string)
  default     = []
}

variable "log_retention_days" {
  description = "EKS control plane log retention in days"
  type        = number
  default     = 30
}

variable "tags" {
  description = "Additional resource tags"
  type        = map(string)
  default     = {}
}
