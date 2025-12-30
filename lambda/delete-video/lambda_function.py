import json
import boto3
import os

s3_client = boto3.client('s3')

def lambda_handler(event, context):
    """
    Delete a video from S3 storage

    Security features:
    - Validates video exists before deletion
    - Returns appropriate error codes
    - Logs deletion attempts for audit
    """

    try:
        # Extract video ID from path parameters
        video_id = event.get('pathParameters', {}).get('id')

        if not video_id:
            return {
                'statusCode': 400,
                'headers': {
                    'Access-Control-Allow-Origin': '*',
                    'Access-Control-Allow-Methods': 'DELETE, OPTIONS',
                    'Access-Control-Allow-Headers': 'Content-Type'
                },
                'body': json.dumps({
                    'error': 'Video ID is required'
                })
            }

        bucket_name = os.environ['BUCKET_NAME']

        # Check if object exists first
        try:
            s3_client.head_object(Bucket=bucket_name, Key=video_id)
        except s3_client.exceptions.NoSuchKey:
            return {
                'statusCode': 404,
                'headers': {
                    'Access-Control-Allow-Origin': '*',
                    'Access-Control-Allow-Methods': 'DELETE, OPTIONS',
                    'Access-Control-Allow-Headers': 'Content-Type'
                },
                'body': json.dumps({
                    'error': 'Video not found'
                })
            }

        # Delete the object
        s3_client.delete_object(Bucket=bucket_name, Key=video_id)

        print(f"Successfully deleted video: {video_id}")

        return {
            'statusCode': 200,
            'headers': {
                'Access-Control-Allow-Origin': '*',
                'Access-Control-Allow-Methods': 'DELETE, OPTIONS',
                'Access-Control-Allow-Headers': 'Content-Type'
            },
            'body': json.dumps({
                'message': f'Video {video_id} deleted successfully'
            })
        }

    except Exception as e:
        print(f"Error deleting video: {str(e)}")
        return {
            'statusCode': 500,
            'headers': {
                'Access-Control-Allow-Origin': '*',
                'Access-Control-Allow-Methods': 'DELETE, OPTIONS',
                'Access-Control-Allow-Headers': 'Content-Type'
            },
            'body': json.dumps({
                'error': 'Failed to delete video'
            })
        }