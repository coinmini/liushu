import oss2
from typing import Optional
from app.config import settings


class OSSService:
    """阿里云 OSS 文件上传服务"""

    def __init__(self):
        self._bucket = None

    @property
    def is_available(self) -> bool:
        return all([
            settings.OSS_ACCESS_KEY,
            settings.OSS_ACCESS_SECRET,
            settings.OSS_BUCKET,
            settings.OSS_ENDPOINT,
        ])

    @property
    def bucket(self):
        if self._bucket is None:
            auth = oss2.Auth(settings.OSS_ACCESS_KEY, settings.OSS_ACCESS_SECRET)
            self._bucket = oss2.Bucket(auth, settings.OSS_ENDPOINT, settings.OSS_BUCKET)
        return self._bucket

    def upload_file(self, local_path: str, oss_key: str) -> Optional[str]:
        """上传本地文件到 OSS，返回公网 URL"""
        if not self.is_available:
            return None

        self.bucket.put_object_from_file(oss_key, local_path)
        return f"https://{settings.OSS_BUCKET}.{settings.OSS_ENDPOINT}/{oss_key}"

    def upload_bytes(self, data: bytes, oss_key: str, content_type: str = None) -> Optional[str]:
        """上传字节数据到 OSS，返回公网 URL"""
        if not self.is_available:
            return None

        headers = {"Content-Type": content_type} if content_type else {}
        self.bucket.put_object(oss_key, data, headers=headers)
        return f"https://{settings.OSS_BUCKET}.{settings.OSS_ENDPOINT}/{oss_key}"


oss_service = OSSService()
