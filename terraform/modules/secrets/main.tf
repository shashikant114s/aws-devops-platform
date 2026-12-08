resource "aws_secretsmanager_secret" "application" {
  name = "${var.name}/application"

  description = "Runtime configuration secrets for the sample application"

  recovery_window_in_days = var.recovery_window_in_days

  lifecycle {
    prevent_destroy = true
  }

  tags = merge(var.tags, {
    Name = "${var.name}/application"
  })
}
