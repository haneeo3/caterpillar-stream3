# S3 Configuration for Caterpillar Stream
# Video storage bucket with security-first approach

# Generate a random suffix to ensure bucket name uniqueness
resource "random_id" "bucket_suffix" {
  byte_length = 4
}

# Main video storage bucket
resource "aws_s3_bucket" "video_storage" {
  bucket = "${var.project_name}-videos-${random_id.bucket_suffix.hex}"

  # Prevent accidental deletion in production
  lifecycle {
    prevent_destroy = true
  }

  tags = {
    Name        = "${var.project_name}-video-storage"
    Description = "Storage for short-form videos"
  }
}

# Bucket Owner Enforced (ACLs disabled) - Security best practice
resource "aws_s3_bucket_ownership_controls" "video_storage_ownership" {
  bucket = aws_s3_bucket.video_storage.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

# Block ALL public access - Videos are private by default
resource "aws_s3_bucket_public_access_block" "video_storage_pab" {
  bucket = aws_s3_bucket.video_storage.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Server-side encryption for video files
resource "aws_s3_bucket_server_side_encryption_configuration" "video_storage_encryption" {
  bucket = aws_s3_bucket.video_storage.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256" # Free tier friendly
    }
    bucket_key_enabled = true
  }
}

# Versioning disabled to save storage costs (Free Tier conscious)
resource "aws_s3_bucket_versioning" "video_storage_versioning" {
  bucket = aws_s3_bucket.video_storage.id

  versioning_configuration {
    status = "Disabled"
  }
}

# Optional lifecycle rule for automatic cleanup
resource "aws_s3_bucket_lifecycle_configuration" "video_storage_lifecycle" {
  count  = var.enable_lifecycle_cleanup ? 1 : 0
  bucket = aws_s3_bucket.video_storage.id

  rule {
    id     = "video_cleanup"
    status = "Enabled"

    expiration {
      days = var.video_lifecycle_days
    }

    # Clean up incomplete multipart uploads after 1 day
    abort_incomplete_multipart_upload {
      days_after_initiation = 1
    }
  }
}

# CORS configuration for browser uploads via pre-signed URLs
resource "aws_s3_bucket_cors_configuration" "video_storage_cors" {
  bucket = aws_s3_bucket.video_storage.id

  cors_rule {
    allowed_headers = ["*"]
    allowed_methods = ["PUT", "POST", "GET"]
    allowed_origins = ["*"] # Restrict to your domain in production
    expose_headers  = ["ETag"]
    max_age_seconds = 3000
  }
}

# Static website bucket for frontend hosting
resource "aws_s3_bucket" "website" {
  bucket = "${var.project_name}-website-${random_id.bucket_suffix.hex}"

  tags = {
    Name        = "${var.project_name}-website"
    Description = "Static website hosting for Caterpillar Stream frontend"
  }
}

# Website configuration
resource "aws_s3_bucket_website_configuration" "website_config" {
  bucket = aws_s3_bucket.website.id

  index_document {
    suffix = "index.html"
  }

  error_document {
    key = "error.html"
  }
}

# Public access for website bucket (required for static website hosting)
resource "aws_s3_bucket_public_access_block" "website_pab" {
  bucket = aws_s3_bucket.website.id

  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

# Website bucket policy for public read access
resource "aws_s3_bucket_policy" "website_policy" {
  bucket = aws_s3_bucket.website.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadGetObject"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.website.arn}/*"
      }
    ]
  })
}

# Website bucket ownership controls
resource "aws_s3_bucket_ownership_controls" "website_ownership" {
  bucket = aws_s3_bucket.website.id

  rule {
    object_ownership = "BucketOwnerPreferred"
  }
}