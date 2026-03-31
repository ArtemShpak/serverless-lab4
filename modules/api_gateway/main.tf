variable "api_name"             { type = string }
variable "lambda_invoke_arn"     { type = string }
variable "lambda_function_name"  { type = string }

# 1. Define the API Gateway
resource "aws_apigatewayv2_api" "main" {
  name          = var.api_name
  protocol_type = "HTTP"
}

# 2. Define the Default Stage
resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.main.id
  name        = "$default"
  auto_deploy = true
}

# 3. Define the Lambda Integration
resource "aws_apigatewayv2_integration" "lambda" {
  api_id           = aws_apigatewayv2_api.main.id
  integration_type = "AWS_PROXY"
  integration_uri  = var.lambda_invoke_arn
}

# 4. Route: Latest Report
resource "aws_apigatewayv2_route" "latest_report" {
  api_id    = aws_apigatewayv2_api.main.id
  route_key = "GET /reports/weekly/latest"
  target    = "integrations/${aws_apigatewayv2_integration.lambda.id}"
}

# 5. Route: Audio Route
resource "aws_apigatewayv2_route" "audio_route" {
  api_id    = aws_apigatewayv2_api.main.id
  route_key = "GET /reports/weekly/audio"
  target    = "integrations/${aws_apigatewayv2_integration.lambda.id}"
}

# 6. Lambda Permission
resource "aws_lambda_permission" "api_gw" {
  statement_id  = "AllowExecutionFromAPIGateway"
  action        = "lambda:InvokeFunction"
  function_name = var.lambda_function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.main.execution_arn}/*/*"
}

# 7. Оновлені Outputs (тепер з повними шляхами)
output "latest_report_url" {
  value = "${aws_apigatewayv2_api.main.api_endpoint}/reports/weekly/latest"
}

output "audio_report_url" {
  value = "${aws_apigatewayv2_api.main.api_endpoint}/reports/weekly/audio"
}