# Outputs for Caterpillar Stream Infrastructure

# API Gateway URL for frontend configuration
output "api_gateway_url" {
  description = "URL of the API Gateway HTTP API"
  value       = aws_apigatewayv2_api.caterpillar_api.api_endpoint
}

# S3 bucket names
output "video_storage_bucket" {
  description = "Name of the S3 bucket storing videos"
  value       = aws_s3_bucket.video_storage.bucket
}

output "website_bucket" {
  description = "Name of the S3 bucket hosting the website"
  value       = aws_s3_bucket.website.bucket
}

# Website URL
output "website_url" {
  description = "URL of the static website"
  value       = "http://${aws_s3_bucket.website.bucket}.s3-website-${var.aws_region}.amazonaws.com"
}

# Lambda function names
output "lambda_functions" {
  description = "Names of the deployed Lambda functions"
  value = {
    upload_url   = aws_lambda_function.upload_url.function_name
    list_videos  = aws_lambda_function.list_videos.function_name
    delete_video = aws_lambda_function.delete_video.function_name
  }
}

# Configuration instructions
output "deployment_instructions" {
  description = "Instructions for completing the deployment"
  value = <<EOF
Deployment complete! Follow these steps to use your Caterpillar Stream platform:

1. Upload frontend files to S3:
   aws s3 cp frontend/ s3://${aws_s3_bucket.website.bucket}/ --recursive

2. Update API configuration in app.js:
   Replace 'YOUR_API_GATEWAY_URL' with: ${aws_apigatewayv2_api.caterpillar_api.api_endpoint}

3. Access your website at:
   http://${aws_s3_bucket.website.bucket}.s3-website-${var.aws_region}.amazonaws.com

4. API Endpoints available:
   - POST ${aws_apigatewayv2_api.caterpillar_api.api_endpoint}/upload-url
   - GET  ${aws_apigatewayv2_api.caterpillar_api.api_endpoint}/videos
   - DELETE ${aws_apigatewayv2_api.caterpillar_api.api_endpoint}/video/{id}

Your serverless video platform is ready to use!
EOF
}

# Security and cost reminders
output "important_notes" {
  description = "Important security and cost optimization notes"
  value = <<EOF
IMPORTANT REMINDERS:

Security:
- S3 video bucket is private by default (good!)
- API has basic throttling enabled
- All Lambda functions use least-privilege IAM roles
- CORS is configured for web browsers

Cost Optimization:
- All services are Free Tier eligible
- Lambda functions use minimum memory (128MB)
- CloudWatch logs retention set to 7 days
- S3 lifecycle rules can be enabled for automatic cleanup

Next Steps (Optional):
- Restrict CORS origins to your domain
- Add CloudFront for better performance
- Enable Cognito for user authentication
- Add CloudWatch alarms for monitoring

Free Tier Limits to Monitor:
- Lambda: 1M requests/month, 400,000 GB-seconds compute time
- S3: 5GB storage, 20,000 GET requests, 2,000 PUT requests
- API Gateway: 1M requests/month
EOF
}

# Resource identifiers for management
output "resource_identifiers" {
  description = "Key resource identifiers for management"
  value = {
    api_gateway_id = aws_apigatewayv2_api.caterpillar_api.id
    lambda_role_arn = aws_iam_role.lambda_execution_role.arn
    cloudwatch_log_groups = [
      aws_cloudwatch_log_group.upload_url_logs.name,
      aws_cloudwatch_log_group.list_videos_logs.name,
      aws_cloudwatch_log_group.delete_video_logs.name,
      aws_cloudwatch_log_group.api_gateway_logs.name
    ]
  }
}