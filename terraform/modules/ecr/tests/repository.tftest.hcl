mock_provider "aws" {}

variables {
  repository_name               = "test-repository"
  max_image_count               = 50
  untagged_image_retention_days = 7
}

run "verify_repository_security" {
  command = plan

  assert {
    condition = (
      aws_ecr_repository.this.image_tag_mutability ==
      "IMMUTABLE"
    )

    error_message = "ECR image tags must be immutable."
  }

  assert {
    condition = (
      aws_ecr_repository.this
      .image_scanning_configuration[0]
      .scan_on_push == true
    )

    error_message = "Image scanning on push must be enabled."
  }

  assert {
    condition = (
      aws_ecr_repository.this
      .encryption_configuration[0]
      .encryption_type == "AES256"
    )

    error_message = "ECR encryption must be enabled."
  }

  assert {
    condition     = aws_ecr_repository.this.force_delete == false
    error_message = "Force deletion must be disabled."
  }
}

run "verify_lifecycle_policy" {
  command = plan

  assert {
    condition = (
      length(
        jsondecode(aws_ecr_lifecycle_policy.this.policy).rules
      ) == 2
    )

    error_message = "Two lifecycle rules must be configured."
  }

  assert {
    condition = (
      jsondecode(aws_ecr_lifecycle_policy.this.policy)
      .rules[0].selection.tagStatus == "untagged"
    )

    error_message = "The first rule must target untagged images."
  }

  assert {
    condition = (
      jsondecode(aws_ecr_lifecycle_policy.this.policy)
      .rules[0].selection.countNumber == 7
    )

    error_message = "Untagged image retention must be seven days."
  }

  assert {
    condition = (
      jsondecode(aws_ecr_lifecycle_policy.this.policy)
      .rules[1].selection.countNumber == 50
    )

    error_message = "The maximum retained image count must be 50."
  }
}

run "reject_invalid_image_count" {
  command = plan

  variables {
    max_image_count = 0
  }

  expect_failures = [
    var.max_image_count
  ]
}

run "reject_invalid_retention_period" {
  command = plan

  variables {
    untagged_image_retention_days = 0
  }

  expect_failures = [
    var.untagged_image_retention_days
  ]
}
