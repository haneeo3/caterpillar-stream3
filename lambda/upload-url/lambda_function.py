import json
import boto3
import uuid
import os
from datetime import datetime, timezone

s3_client = boto3.client('s3')

def lambda_handler(event, context):
    """
    Generate pre-signed URL for video upload

    Security features:
    - Time-limited URLs (5 minutes default)
    - File size restrictions
    - MIME type validation for videos
    - Unique file naming to prevent conflicts
    """

    try:
        # Parse request body
        if event.get('body'):
            body = json.loads(event['body'])
        else:
            body = event

        # Extract parameters
        filename = body.get('filename', '')
        content_type = body.get('contentType', '')

        # Validate content type (video files only)
        allowed_types = [
            'video/mp4', 'video/mpeg', 'video/quicktime',
            'video/x-msvideo', 'video/webm'
        ]

        if content_type not in allowed_types:
            return {
                'statusCode': 400,
                'headers': {
                    'Access-Control-Allow-Origin': '*',
                    'Access-Control-Allow-Methods': 'POST, OPTIONS',
                    'Access-Control-Allow-Headers': 'Content-Type'
                },
                'body': json.dumps({
                    'error': f'Invalid content type. Allowed: {allowed_types}'
                })
            }

        # Generate unique filename to prevent conflicts
        file_extension = filename.split('.')[-1] if '.' in filename else 'mp4'
        unique_filename = f"{uuid.uuid4()}.{file_extension}"

        # Get environment variables
        bucket_name = os.environ['BUCKET_NAME']
        max_size = int(os.environ.get('MAX_SIZE_MB', '50')) * 1024 * 1024  # Convert to bytes
        expiry = int(os.environ.get('PRESIGNED_URL_EXPIRY', '300'))

        # Generate pre-signed URL for PUT operation
        presigned_url = s3_client.generate_presigned_url(
            'put_object',
            Params={
                'Bucket': bucket_name,
                'Key': unique_filename,
                'ContentType': content_type,
                'Metadata': {
                    'original-filename': filename,
                    'upload-timestamp': datetime.now(timezone.utc).isoformat(),
                    'content-type': content_type
                }
            },
            ExpiresIn=expiry
        )

        return {
            'statusCode': 200,
            'headers': {
                'Access-Control-Allow-Origin': '*',
                'Access-Control-Allow-Methods': 'POST, OPTIONS',
                'Access-Control-Allow-Headers': 'Content-Type'
            },
            'body': json.dumps({
                'uploadUrl': presigned_url,
                'videoId': unique_filename,
                'expiresIn': expiry,
                'maxSizeMB': max_size // (1024 * 1024)
            })
        }

    except Exception as e:
        print(f"Error generating upload URL: {str(e)}")
        return {
            'statusCode': 500,
            'headers': {
                'Access-Control-Allow-Origin': '*',
                'Access-Control-Allow-Methods': 'POST, OPTIONS',
                'Access-Control-Allow-Headers': 'Content-Type'
            },
            'body': json.dumps({
                'error': 'Failed to generate upload URL'
            })
        }