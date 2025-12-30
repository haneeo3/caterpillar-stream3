import json
import boto3
import os
from datetime import datetime

s3_client = boto3.client('s3')

def lambda_handler(event, context):
    """
    List all videos in the bucket

    Uses S3 object listing API to retrieve video metadata.
    No database required - all metadata derived from S3 objects.
    """

    try:
        bucket_name = os.environ['BUCKET_NAME']

        # List objects in the bucket
        response = s3_client.list_objects_v2(Bucket=bucket_name)

        videos = []

        if 'Contents' in response:
            for obj in response['Contents']:
                try:
                    # Get object metadata
                    head_response = s3_client.head_object(
                        Bucket=bucket_name,
                        Key=obj['Key']
                    )

                    # Extract metadata (fallback to defaults if not present)
                    metadata = head_response.get('Metadata', {})
                    original_filename = metadata.get('original-filename', obj['Key'])
                    upload_timestamp = metadata.get('upload-timestamp', obj['LastModified'].isoformat())
                    content_type = head_response.get('ContentType', 'video/mp4')

                    # Generate signed URL for viewing (1 hour expiry)
                    view_url = s3_client.generate_presigned_url(
                        'get_object',
                        Params={
                            'Bucket': bucket_name,
                            'Key': obj['Key']
                        },
                        ExpiresIn=3600  # 1 hour
                    )

                    video_info = {
                        'videoId': obj['Key'],
                        'originalFilename': original_filename,
                        'uploadTimestamp': upload_timestamp,
                        'size': obj['Size'],
                        'contentType': content_type,
                        'viewUrl': view_url,
                        'lastModified': obj['LastModified'].isoformat()
                    }

                    videos.append(video_info)

                except Exception as e:
                    print(f"Error processing object {obj['Key']}: {str(e)}")
                    continue

        # Sort by upload timestamp (newest first)
        videos.sort(key=lambda x: x['uploadTimestamp'], reverse=True)

        return {
            'statusCode': 200,
            'headers': {
                'Access-Control-Allow-Origin': '*',
                'Access-Control-Allow-Methods': 'GET, OPTIONS',
                'Access-Control-Allow-Headers': 'Content-Type'
            },
            'body': json.dumps({
                'videos': videos,
                'count': len(videos)
            })
        }

    except Exception as e:
        print(f"Error listing videos: {str(e)}")
        return {
            'statusCode': 500,
            'headers': {
                'Access-Control-Allow-Origin': '*',
                'Access-Control-Allow-Methods': 'GET, OPTIONS',
                'Access-Control-Allow-Headers': 'Content-Type'
            },
            'body': json.dumps({
                'error': 'Failed to list videos'
            })
        }