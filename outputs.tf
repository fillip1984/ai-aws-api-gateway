output "api_base_url" {
  description = "Base URL for API Gateway HTTP API"
  value       = aws_apigatewayv2_stage.default.invoke_url
}

output "hello_url" {
  description = "Invoke URL for GET /hello"
  value       = "${aws_apigatewayv2_stage.default.invoke_url}/hello"
}

output "lambda_name" {
  description = "Created Lambda function name"
  value       = aws_lambda_function.hello.function_name
}
