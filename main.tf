# Pin Terraform/OpenTofu and provider versions for reproducible builds.
terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.4"
    }
  }
}

# Configure the AWS provider using the region from variables.tf.
provider "aws" {
  region = var.aws_region

  # Apply common tags to all AWS resources that support tagging.
  default_tags {
    tags = local.common_tags
  }
}

# Shared tags used to identify this deployment as one workload.
locals {
  # Put additional_tags first, then required tags so critical keys
  # (Workload, Project, ManagedBy) cannot be overridden or removed.
  common_tags = merge(
    var.additional_tags,
    {
      Workload  = var.workload_name
      Project   = var.project_name
      ManagedBy = "OpenTofu"
    }
  )
}

# Package the Lambda source code from ./lambda into lambda.zip.
# The zip file is referenced by aws_lambda_function below.
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_dir  = "${path.module}/lambda"
  output_path = "${path.module}/lambda.zip"
}

# IAM role assumed by Lambda at runtime.
# The trust policy allows the Lambda service to assume this role.
resource "aws_iam_role" "lambda_exec_role" {
  name = "${var.project_name}-lambda-exec-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })
}

# Attach AWS managed policy so Lambda can write logs to CloudWatch.
resource "aws_iam_role_policy_attachment" "lambda_basic_logs" {
  role       = aws_iam_role.lambda_exec_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# Create the Python Lambda function.
# source_code_hash ensures code updates are detected and deployed.
resource "aws_lambda_function" "hello" {
  function_name = "${var.project_name}-hello"
  role          = aws_iam_role.lambda_exec_role.arn
  runtime       = "python3.12"
  handler       = "handler.lambda_handler"

  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256

  timeout = 10

  depends_on = [aws_iam_role_policy_attachment.lambda_basic_logs]
}

# Create an API Gateway v2 HTTP API (lightweight API Gateway option).
resource "aws_apigatewayv2_api" "http_api" {
  name          = "${var.project_name}-http-api"
  protocol_type = "HTTP"
}

# Connect API Gateway to Lambda using AWS_PROXY integration.
# payload_format_version 2.0 matches HTTP API event format.
resource "aws_apigatewayv2_integration" "lambda_integration" {
  api_id                 = aws_apigatewayv2_api.http_api.id
  integration_type       = "AWS_PROXY"
  integration_uri        = aws_lambda_function.hello.invoke_arn
  payload_format_version = "2.0"
}

# Define route: GET /hello -> Lambda integration.
resource "aws_apigatewayv2_route" "hello_get" {
  api_id    = aws_apigatewayv2_api.http_api.id
  route_key = "GET /hello"
  target    = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
}

# Define route: POST /policy-updates -> Lambda integration.
resource "aws_apigatewayv2_route" "policy_updates_post" {
  api_id    = aws_apigatewayv2_api.http_api.id
  route_key = "POST /policy-updates"
  target    = "integrations/${aws_apigatewayv2_integration.lambda_integration.id}"
}

# Use the default stage and auto-deploy route/integration updates.
resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.http_api.id
  name        = "$default"
  auto_deploy = true
}

# Grant API Gateway permission to invoke this Lambda function.
# source_arn scopes permission to this API's execution ARN.
resource "aws_lambda_permission" "allow_apigw" {
  statement_id  = "AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.hello.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.http_api.execution_arn}/*/*"
}
