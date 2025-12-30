# Variables for Caterpillar Stream Infrastructure

variable "aws_region" {
  description = "AWS region for deployment"
  type        = string
  default     = "us-east-1" # Free tier friendly, low latency for most users
}

variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "caterpillar-stream"
}

variable "max_video_size_mb" {
  description = "Maximum video file size in MB"
  type        = number
  default     = 50 # Reasonable for 60-second videos
}

variable "presigned_url_expiry" {
  description = "Pre-signed URL expiry time in seconds"
  type        = number
  default     = 300 # 5 minutes
}

variable "video_lifecycle_days" {
  description = "Days after which videos are automatically deleted (optional cleanup)"
  type        = number
  default     = 90 # 3 months retention
}

variable "enable_lifecycle_cleanup" {
  description = "Enable automatic cleanup of old videos"
  type        = bool
  default     = false # Disabled by default
}