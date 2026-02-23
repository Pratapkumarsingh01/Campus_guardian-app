"""
S3-Compatible Storage Service
"""

import boto3
from botocore.exceptions import ClientError
from app.core.config import settings
from typing import Optional
import os


class S3Service:
    """S3-compatible storage service"""
    
    def __init__(self):
        self.s3_client = None
        if settings.S3_ACCESS_KEY and settings.S3_SECRET_KEY:
            try:
                self.s3_client = boto3.client(
                    's3',
                    endpoint_url=settings.S3_ENDPOINT,
                    aws_access_key_id=settings.S3_ACCESS_KEY,
                    aws_secret_access_key=settings.S3_SECRET_KEY,
                    region_name=settings.S3_REGION
                )
            except Exception as e:
                print(f"Warning: S3 client initialization failed: {e}")
    
    async def upload_file(
        self,
        file_content: bytes,
        file_path: str,
        content_type: str = "application/octet-stream"
    ) -> Optional[str]:
        """Upload file to S3"""
        if not self.s3_client:
            # Fallback to local storage
            return await self._upload_local(file_content, file_path, content_type)
        
        try:
            self.s3_client.put_object(
                Bucket=settings.S3_BUCKET,
                Key=file_path,
                Body=file_content,
                ContentType=content_type
            )
            
            # Generate URL
            if settings.S3_ENDPOINT.startswith("https://s3.amazonaws.com"):
                url = f"https://{settings.S3_BUCKET}.s3.{settings.S3_REGION}.amazonaws.com/{file_path}"
            else:
                url = f"{settings.S3_ENDPOINT}/{settings.S3_BUCKET}/{file_path}"
            
            return url
        except ClientError as e:
            print(f"S3 upload error: {e}")
            # Fallback to local
            return await self._upload_local(file_content, file_path, content_type)
    
    async def _upload_local(
        self,
        file_content: bytes,
        file_path: str,
        content_type: str
    ) -> str:
        """Fallback to local file storage"""
        local_path = os.path.join("/app/media", file_path)
        os.makedirs(os.path.dirname(local_path), exist_ok=True)
        
        with open(local_path, "wb") as f:
            f.write(file_content)
        
        # Return relative URL
        return f"/media/{file_path}"
    
    async def delete_file(self, file_path: str) -> bool:
        """Delete file from S3"""
        if not self.s3_client:
            # Delete from local
            local_path = os.path.join("/app/media", file_path)
            if os.path.exists(local_path):
                os.remove(local_path)
                return True
            return False
        
        try:
            self.s3_client.delete_object(
                Bucket=settings.S3_BUCKET,
                Key=file_path
            )
            return True
        except ClientError as e:
            print(f"S3 delete error: {e}")
            return False
    
    async def get_file_url(self, file_path: str, expires_in: int = 3600) -> Optional[str]:
        """Get presigned URL for file"""
        if not self.s3_client:
            return f"/media/{file_path}"
        
        try:
            url = self.s3_client.generate_presigned_url(
                'get_object',
                Params={'Bucket': settings.S3_BUCKET, 'Key': file_path},
                ExpiresIn=expires_in
            )
            return url
        except ClientError as e:
            print(f"S3 URL generation error: {e}")
            return None

