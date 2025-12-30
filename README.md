# 🐛 Caterpillar Stream

A fully serverless, AWS Free Tier-friendly short-video streaming platform built for simplicity, security, and cost optimization.

## Architecture Overview

Caterpillar Stream is designed as a lightweight, production-ready serverless application that allows users to upload, view, and delete short videos (≤60 seconds) without any server management or complex infrastructure.

### Key Design Principles

- **🚀 Fully Serverless**: No EC2, Auto Scaling Groups, Load Balancers, or ECS/EKS
- **💰 Free Tier Optimized**: Designed to stay within AWS Free Tier limits
- **🔒 Secure by Default**: Private S3 buckets, IAM least-privilege, pre-signed URLs
- **⚡ Lightweight & Fast**: Minimal dependencies, optimized for performance
- **🛠 Simple to Maintain**: Clear architecture, well-documented code

## Architecture Components

### 1. Video Storage (Amazon S3)
- **Private S3 bucket** with Bucket Owner Enforced (ACLs disabled)
- **Block all public access** for security
- **Server-side encryption** (AES256)
- **Optional lifecycle rules** for automatic cleanup
- **CORS configuration** for browser uploads

**Design Decision**: S3-only storage eliminates the need for databases while providing durability and scalability.

### 2. Upload Flow (Pre-signed URLs)
- **Lambda function** generates time-limited pre-signed PUT URLs (5 minutes default)
- **File validation**: Size limits (50MB), MIME type restrictions
- **Direct S3 uploads** from browser using pre-signed URLs

**Why Pre-signed URLs?**
- Eliminates API Gateway payload limits
- Reduces Lambda execution time and cost
- Provides secure, time-limited access
- Offloads upload traffic from our infrastructure

### 3. Video Access (Signed GET URLs)
- Videos served via **signed S3 GET URLs** (1 hour expiry)
- **Private bucket** ensures content security
- **No CloudFront** initially to maintain Free Tier limits

**Trade-offs**: Direct S3 access vs CloudFront
- **Direct S3**: Free Tier friendly, simpler setup, adequate for small-scale
- **CloudFront**: Better performance, additional costs, complexity

### 4. API Layer (API Gateway HTTP API)
- **HTTP API** instead of REST API (up to 70% cost reduction)
- **Three endpoints**:
  - `POST /upload-url` - Generate upload URLs
  - `GET /videos` - List all videos with metadata
  - `DELETE /video/{id}` - Delete specific video
- **Built-in CORS** support
- **Basic throttling** for security

**Why HTTP API over REST API?**
- Lower latency and cost
- Simpler configuration
- Built-in CORS
- Perfect for proxy integrations to Lambda

### 5. Compute (AWS Lambda)
- **Three stateless functions**:
  - **Upload URL Generator**: Creates pre-signed URLs with validation
  - **Video Lister**: Lists videos using S3 API, generates view URLs
  - **Video Deleter**: Securely removes videos from storage
- **Memory optimized**: 128MB (minimum) for cost efficiency
- **Python 3.11 runtime**

### 6. Metadata (No Database Required)
Instead of DynamoDB or RDS, we use:
- **S3 object keys** for video IDs
- **S3 object metadata** for original filenames, upload timestamps
- **S3 ListObjects API** for video discovery

**Why No Database?**
- Eliminates additional cost and complexity
- S3 metadata sufficient for simple video platform
- Reduces infrastructure components to maintain
- Stays within Free Tier easily

### 7. Frontend (S3 Static Website Hosting)
- **S3 Static Website Hosting** for the simplest, lowest-cost option
- **Responsive web interface** with drag-drop upload
- **Direct API integration** via JavaScript
- **No CloudFront** required initially

### 8. Security & Monitoring
- **IAM roles** with least-privilege permissions
- **CloudWatch Logs** for all Lambda functions and API Gateway
- **API throttling** to prevent abuse
- **Private S3 buckets** with no public access

## File Structure

```
caterpillar-stream/
├── main.tf                 # Main Terraform configuration
├── variables.tf            # Input variables
├── s3.tf                   # S3 buckets and policies
├── lambda.tf               # Lambda functions and IAM roles
├── api-gateway.tf          # API Gateway HTTP API
├── outputs.tf              # Output values
├── .gitignore             # Git ignore patterns
├── README.md              # This documentation
├── lambda/
│   ├── upload-url/
│   │   └── lambda_function.py
│   ├── list-videos/
│   │   └── lambda_function.py
│   └── delete-video/
│       └── lambda_function.py
└── frontend/
    ├── index.html         # Main web interface
    ├── app.js            # Frontend JavaScript
    └── error.html        # 404 error page
```

## Deployment

### Prerequisites

1. **AWS CLI** configured with appropriate credentials
2. **Terraform** installed (>= 1.0)
3. AWS account with Free Tier available

### Steps

1. **Clone and initialize**:
   ```bash
   git clone <repository>
   cd caterpillar-stream
   terraform init
   ```

2. **Deploy infrastructure**:
   ```bash
   terraform plan
   terraform apply
   ```

3. **Upload frontend files**:
   ```bash
   # Get the website bucket name from Terraform outputs
   aws s3 cp frontend/ s3://WEBSITE_BUCKET_NAME/ --recursive
   ```

4. **Configure API endpoint**:
   - Update `app.js` with the API Gateway URL from Terraform outputs
   - Re-upload the updated file:
   ```bash
   aws s3 cp frontend/app.js s3://WEBSITE_BUCKET_NAME/app.js
   ```

5. **Access your platform**:
   - Website URL will be in Terraform outputs
   - Format: `http://BUCKET_NAME.s3-website-REGION.amazonaws.com`

## Free Tier Usage

This platform is designed to stay within AWS Free Tier limits:

### Monthly Limits
- **Lambda**: 1M requests, 400,000 GB-seconds compute time
- **S3**: 5GB storage, 20,000 GET requests, 2,000 PUT requests
- **API Gateway**: 1M requests
- **CloudWatch**: 5GB log ingestion, 10 custom metrics

### Optimizations
- Lambda functions use minimum memory (128MB)
- Short CloudWatch log retention (7 days)
- No NAT Gateways or VPC endpoints
- No DynamoDB or RDS usage
- Minimal data transfer through direct S3 uploads

## Security Considerations

### Implemented Security Measures
- **Private S3 buckets** with public access blocked
- **Pre-signed URLs** with time limits and file type validation
- **IAM least-privilege** roles for Lambda functions
- **API throttling** to prevent abuse
- **HTTPS** for all API communications

### Production Hardening (Optional)
- Restrict CORS origins to your domain
- Add Cognito for user authentication
- Implement API keys or JWT tokens
- Add CloudFront with WAF for additional protection
- Enable S3 access logging
- Add CloudWatch alarms for monitoring

## Cost Optimization Features

1. **HTTP API** instead of REST API (70% cost reduction)
2. **Minimum Lambda memory** allocation (128MB)
3. **Short log retention** (7 days)
4. **No database** - S3 metadata only
5. **Optional lifecycle rules** for automatic cleanup
6. **Direct S3 uploads** to minimize Lambda usage

## Scaling Considerations

This architecture can handle significant traffic within Free Tier:
- **~30,000 video uploads** per month (assuming 2KB Lambda execution each)
- **~150,000 video views** per month
- **5GB total video storage**

For growth beyond Free Tier:
- Add CloudFront for global CDN
- Implement Cognito for user management
- Add DynamoDB for advanced metadata features
- Consider S3 Transfer Acceleration

## API Endpoints

### POST /upload-url
Generate a pre-signed URL for video upload.

**Request**:
```json
{
  "filename": "my-video.mp4",
  "contentType": "video/mp4"
}
```

**Response**:
```json
{
  "uploadUrl": "https://s3.amazonaws.com/bucket/key?signature",
  "videoId": "uuid-generated-filename.mp4",
  "expiresIn": 300,
  "maxSizeMB": 50
}
```

### GET /videos
List all uploaded videos.

**Response**:
```json
{
  "videos": [
    {
      "videoId": "uuid.mp4",
      "originalFilename": "my-video.mp4",
      "uploadTimestamp": "2024-01-01T12:00:00Z",
      "size": 5242880,
      "contentType": "video/mp4",
      "viewUrl": "https://s3.amazonaws.com/bucket/key?signature"
    }
  ],
  "count": 1
}
```

### DELETE /video/{id}
Delete a specific video.

**Response**:
```json
{
  "message": "Video uuid.mp4 deleted successfully"
}
```

## Troubleshooting

### Common Issues

1. **CORS Errors**: Ensure API Gateway CORS is properly configured
2. **Upload Failures**: Check file size limits and content type validation
3. **Access Denied**: Verify IAM roles have correct S3 permissions
4. **Website Not Loading**: Confirm S3 static website hosting is enabled

### Monitoring

Check CloudWatch Logs for:
- **Lambda function logs**: `/aws/lambda/caterpillar-stream-*`
- **API Gateway logs**: `/aws/apigateway/caterpillar-stream`

### Clean Up

To destroy all resources:
```bash
terraform destroy
```

**Note**: Ensure S3 buckets are empty before destroying infrastructure.

## Contributing

This is a reference architecture designed for learning and small-scale deployment. For production use, consider additional security hardening and monitoring.

## License

MIT License - See LICENSE file for details.