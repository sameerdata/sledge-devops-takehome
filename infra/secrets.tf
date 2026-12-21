# Container for the app's secrets. The value is set outside Terraform
# so it never appears in code or in Terraform state.
resource "aws_secretsmanager_secret" "app" {
  name_prefix             = "${var.project}-app-"
  description             = "Runtime secrets for the API"
  recovery_window_in_days = 7
}