# Lambda Functions for Caterpillar Stream
# All functions are serverless and Free Tier optimized

# Random ID for unique resource naming
resource "random_id" "lambda_suffix" {
  byte_length = 4
}

# IAM Role for Lambda functions
resource "aws_iam_role" "lambda_execution_role" {
  name = "${var.project_name}-lambda-role-${random_id.lambda_suffix.hex}"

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

  tags = {
    Name = "${var.project_name}-lambda-execution-role"
  }
}

# Basic Lambda execution policy
resource "aws_iam_role_policy_attachment" "lambda_basic_execution" {
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
  role       = aws_iam_role.lambda_execution_role.name
}

# Custom policy for S3 access with least-privilege permissions
resource "aws_iam_role_policy" "lambda_s3_policy" {
  name = "${var.project_name}-lambda-s3-policy"
  role = aws_iam_role.lambda_execution_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject",
          "s3:ListBucket",
          "s3:GetObjectAttributes"
        ]
        Resource = [
          aws_s3_bucket.video_storage.arn,
          "${aws_s3_bucket.video_storage.arn}/*"
        ]
      }
    ]
  })
}

# Archive Lambda function code for upload-url
data "archive_file" "upload_url_lambda_zip" {
  type        = "zip"
  source_dir  = "${path.module}/lambda/upload-url"
  output_path = "${path.module}/lambda/upload-url.zip"
}

# Upload URL Lambda function
resource "aws_lambda_function" "upload_url" {
  filename         = data.archive_file.upload_url_lambda_zip.output_path
  function_name    = "${var.project_name}-upload-url"
  role            = aws_iam_role.lambda_execution_role.arn
  handler         = "lambda_function.lambda_handler"
  source_code_hash = data.archive_file.upload_url_lambda_zip.output_base64sha256
  runtime         = "python3.11"

  # Free Tier optimized settings
  memory_size = 128 # Minimum memory for cost optimization
  timeout     = 10  # Short timeout for simple operations

  environment {
    variables = {
      BUCKET_NAME              = aws_s3_bucket.video_storage.bucket
      MAX_SIZE_MB              = var.max_video_size_mb
      PRESIGNED_URL_EXPIRY     = var.presigned_url_expiry
    }
  }

  tags = {
    Name        = "${var.project_name}-upload-url"
    Description = "Generate pre-signed URLs for video uploads"
  }
}

# Archive Lambda function code for list-videos
data "archive_file" "list_videos_lambda_zip" {
  type        = "zip"
  source_dir  = "${path.module}/lambda/list-videos"
  output_path = "${path.module}/lambda/list-videos.zip"
}

# List Videos Lambda function
resource "aws_lambda_function" "list_videos" {
  filename         = data.archive_file.list_videos_lambda_zip.output_path
  function_name    = "${var.project_name}-list-videos"
  role            = aws_iam_role.lambda_execution_role.arn
  handler         = "lambda_function.lambda_handler"
  source_code_hash = data.archive_file.list_videos_lambda_zip.output_base64sha256
  runtime         = "python3.11"

  # Free Tier optimized settings
  memory_size = 128
  timeout     = 15 # Slightly longer for listing operations

  environment {
    variables = {
      BUCKET_NAME = aws_s3_bucket.video_storage.bucket
    }
  }

  tags = {
    Name        = "${var.project_name}-list-videos"
    Description = "List all videos and generate view URLs"
  }
}

# Archive Lambda function code for delete-video
data "archive_file" "delete_video_lambda_zip" {
  type        = "zip"
  source_dir  = "${path.module}/lambda/delete-video"
  output_path = "${path.module}/lambda/delete-video.zip"
}

# Delete Video Lambda function
resource "aws_lambda_function" "delete_video" {
  filename         = data.archive_file.delete_video_lambda_zip.output_path
  function_name    = "${var.project_name}-delete-video"
  role            = aws_iam_role.lambda_execution_role.arn
  handler         = "lambda_function.lambda_handler"
  source_code_hash = data.archive_file.delete_video_lambda_zip.output_base64sha256
  runtime         = "python3.11"

  # Free Tier optimized settings
  memory_size = 128
  timeout     = 10

  environment {
    variables = {
      BUCKET_NAME = aws_s3_bucket.video_storage.bucket
    }
  }

  tags = {
    Name        = "${var.project_name}-delete-video"
    Description = "Delete videos from storage"
  }
}

# CloudWatch Log Groups (automatically created but explicitly defined for management)
resource "aws_cloudwatch_log_group" "upload_url_logs" {
  name              = "/aws/lambda/${aws_lambda_function.upload_url.function_name}"
  retention_in_days = 7 # Short retention for cost optimization
}

resource "aws_cloudwatch_log_group" "list_videos_logs" {
  name              = "/aws/lambda/${aws_lambda_function.list_videos.function_name}"
  retention_in_days = 7
}

resource "aws_cloudwatch_log_group" "delete_video_logs" {
  name              = "/aws/lambda/${aws_lambda_function.delete_video.function_name}"
  retention_in_days = 7
}