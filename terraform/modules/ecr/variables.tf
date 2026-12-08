variable "repository_name" {
  description = "Name of the private ECR repository"
  type        = string
}

variable "max_image_count" {
  description = "Maximum number of images retained in the repository"
  type        = number
  default     = 50

  validation {
    condition = (
      var.max_image_count >= 1 &&
      floor(var.max_image_count) == var.max_image_count
    )

    error_message = "Maximum image count must be a positive integer."
  }
}

variable "untagged_image_retention_days" {
  description = "Number of days to retain untagged images"
  type        = number
  default     = 7

  validation {
    condition = (
      var.untagged_image_retention_days >= 1 &&
      floor(var.untagged_image_retention_days) ==
      var.untagged_image_retention_days
    )

    error_message = "Untagged image retention must be a positive integer."
  }
}

variable "tags" {
  description = "Additional resource tags"
  type        = map(string)
  default     = {}
}
