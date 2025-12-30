# API Gateway HTTP API for Caterpillar Stream
# Using HTTP API instead of REST API for cost optimization

# HTTP API is chosen over REST API because:
# 1. Lower cost (up to 70% cheaper)
# 2. Better performance for simple proxy integrations
# 3. Built-in CORS support
# 4. Simplified configuration
# 5. Free Tier friendly

resource "aws_apigatewayv2_api" "caterpillar_api" {
  name          = "${var.project_name}-api"
  protocol_type = "HTTP"
  description   = "Serverless API for Caterpillar Stream video platform"

  # CORS configuration for web browsers
  cors_configuration {
    allow_credentials = false
    allow_headers = [
      "content-type",
      "x-amz-date",
      "authorization",
      "x-api-key",
      "x-amz-security-token",
      "x-amz-user-agent"
    ]
    allow_methods = [
      "GET",
      "HEAD",
      "OPTIONS",
      "POST",
      "PUT",
      "DELETE"
    ]
    allow_origins = ["*"] # Restrict to your domain in production
    expose_headers = []
    max_age = 86400
  }

  tags = {
    Name = "${var.project_name}-http-api"
  }
}

# API Gateway Stage (production)
resource "aws_apigatewayv2_stage" "default" {
  api_id      = aws_apigatewayv2_api.caterpillar_api.id
  name        = "$default"
  auto_deploy = true

  # Basic throttling for security
  throttle_config {
    burst_limit = 100  # Maximum concurrent requests
    rate_limit  = 50   # Requests per second
  }

  # Access logging
  access_log_settings {
    destination_arn = aws_cloudwatch_log_group.api_gateway_logs.arn
    format = jsonencode({
      requestId      = "$context.requestId"
      ip             = "$context.identity.sourceIp"
      requestTime    = "$context.requestTime"
      httpMethod     = "$context.httpMethod"
      routeKey       = "$context.routeKey"
      status         = "$context.status"
      protocol       = "$context.protocol"
      responseLength = "$context.responseLength"
      error          = "$context.error.message"
    })
  }

  tags = {
    Name = "${var.project_name}-api-stage"
  }
}

# CloudWatch Log Group for API Gateway
resource "aws_cloudwatch_log_group" "api_gateway_logs" {
  name              = "/aws/apigateway/${var.project_name}"
  retention_in_days = 7
}

# Lambda integrations for API Gateway

# Upload URL Integration
resource "aws_apigatewayv2_integration" "upload_url_integration" {
  api_id                 = aws_apigatewayv2_api.caterpillar_api.id
  integration_type       = "AWS_PROXY"
  integration_method     = "POST"
  integration_uri        = aws_lambda_function.upload_url.invoke_arn
  payload_format_version = "2.0"
}

# Upload URL Route
resource "aws_apigatewayv2_route" "upload_url_route" {
  api_id    = aws_apigatewayv2_api.caterpillar_api.id
  route_key = "POST /upload-url"
  target    = "integrations/${aws_apigatewayv2_integration.upload_url_integration.id}"
}

# List Videos Integration
resource "aws_apigatewayv2_integration" "list_videos_integration" {
  api_id                 = aws_apigatewayv2_api.caterpillar_api.id
  integration_type       = "AWS_PROXY"
  integration_method     = "POST"
  integration_uri        = aws_lambda_function.list_videos.invoke_arn
  payload_format_version = "2.0"
}

# List Videos Route
resource "aws_apigatewayv2_route" "list_videos_route" {
  api_id    = aws_apigatewayv2_api.caterpillar_api.id
  route_key = "GET /videos"
  target    = "integrations/${aws_apigatewayv2_integration.list_videos_integration.id}"
}

# Delete Video Integration
resource "aws_apigatewayv2_integration" "delete_video_integration" {
  api_id                 = aws_apigatewayv2_api.caterpillar_api.id
  integration_type       = "AWS_PROXY"
  integration_method     = "POST"
  integration_uri        = aws_lambda_function.delete_video.invoke_arn
  payload_format_version = "2.0"
}

# Delete Video Route (with path parameter)
resource "aws_apigatewayv2_route" "delete_video_route" {
  api_id    = aws_apigatewayv2_api.caterpillar_api.id
  route_key = "DELETE /video/{id}"
  target    = "integrations/${aws_apigatewayv2_integration.delete_video_integration.id}"
}

# Lambda Permissions for API Gateway to invoke functions
resource "aws_lambda_permission" "upload_url_permission" {
  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.upload_url.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.caterpillar_api.execution_arn}/*/*"
}

resource "aws_lambda_permission" "list_videos_permission" {
  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.list_videos.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.caterpillar_api.execution_arn}/*/*"
}

resource "aws_lambda_permission" "delete_video_permission" {
  statement_id  = "AllowAPIGatewayInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.delete_video.function_name
  principal     = "apigateway.amazonaws.com"
  source_arn    = "${aws_apigatewayv2_api.caterpillar_api.execution_arn}/*/*"
}