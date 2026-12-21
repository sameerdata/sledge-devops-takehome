# Package the app folder into a zip for Lambda
data "archive_file" "app" {
  type        = "zip"
  source_dir  = "${path.module}/../app"
  output_path = "${path.module}/build/app.zip"
  excludes    = ["test", "coverage"]
}

# Log group created by Terraform so we control retention
resource "aws_cloudwatch_log_group" "api" {
  name              = "/aws/lambda/${var.project}"
  retention_in_days = 14
}

# Role the Lambda function runs as
resource "aws_iam_role" "app" {
  name = "${var.project}-app"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

# Least privilege: only what the app actually does
resource "aws_iam_role_policy" "app" {
  name = "${var.project}-app"
  role = aws_iam_role.app.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ReadFilesForPresignedUrls"
        Effect   = "Allow"
        Action   = ["s3:GetObject"]
        Resource = "${aws_s3_bucket.files.arn}/*"
      },
      {
        Sid      = "ReadAppSecret"
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue"]
        Resource = aws_secretsmanager_secret.app.arn
      },
      {
        Sid      = "WriteOwnLogs"
        Effect   = "Allow"
        Action   = ["logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "${aws_cloudwatch_log_group.api.arn}:*"
      }
    ]
  })
}

resource "aws_lambda_function" "api" {
  function_name    = var.project
  role             = aws_iam_role.app.arn
  runtime          = "nodejs22.x"
  handler          = "src/lambda.handler"
  filename         = data.archive_file.app.output_path
  source_code_hash = data.archive_file.app.output_base64sha256
  timeout          = 10
  memory_size      = 256

  environment {
    variables = {
      BUCKET_NAME = aws_s3_bucket.files.id
      SECRET_ID   = aws_secretsmanager_secret.app.name
    }
  }

  depends_on = [aws_cloudwatch_log_group.api]
}