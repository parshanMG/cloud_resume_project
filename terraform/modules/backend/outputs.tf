# Backend module outputs

output "api_gateway_url" {
  description = "Full URL of the visitor counter endpoint — plug this into counter.js"
  value       = "${trimsuffix(aws_apigatewayv2_stage.default_stage.invoke_url, "/")}/count"
}

output "dynamodb_table_name" {
  description = "Name of the DynamoDB visitor count table"
  value       = aws_dynamodb_table.visitor_count.name
}

output "lambda_function_name" {
  description = "Name of the deployed Lambda function"
  value       = aws_lambda_function.visitor_counter.function_name
}
