variable "name" {
  description = "Name prefix for secret management resources"
  type        = string
}

variable "eks_cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
}

variable "application_namespace" {
  description = "Kubernetes namespace of the application"
  type        = string
  default     = "sample-api"
}

variable "service_account_name" {
  description = "Kubernetes service account authorized to read the secret"
  type        = string
  default     = "sample-api"
}

variable "recovery_window_in_days" {
  description = "Secret recovery period before permanent deletion"
  type        = number
  default     = 30

  validation {
    condition = (
      var.recovery_window_in_days >= 7 &&
      var.recovery_window_in_days <= 30 &&
      floor(var.recovery_window_in_days) ==
      var.recovery_window_in_days
    )

    error_message = "Secret recovery period must be an integer between 7 and 30 days."
  }
}

variable "tags" {
  description = "Additional resource tags"
  type        = map(string)
  default     = {}
}
