from typing import Optional
from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    # DashScope API
    DASHSCOPE_API_KEY: str = ""

    # 百炼 RAG 智能体应用
    BAILIAN_APP_ID: str = ""

    # CosyVoice 声音复刻
    COSYVOICE_CLONED_VOICE_ID: str = ""

    # 阿里云 OSS
    OSS_ACCESS_KEY: Optional[str] = None
    OSS_ACCESS_SECRET: Optional[str] = None
    OSS_BUCKET: Optional[str] = None
    OSS_ENDPOINT: Optional[str] = None

    # 数据库
    DATABASE_URL: str = "postgresql://bolin@localhost:5432/voice_chat"

    # JWT 鉴权
    JWT_SECRET: str = "change-me-in-production"
    JWT_ALGORITHM: str = "HS256"
    JWT_EXPIRE_HOURS: int = 72

    # 微信小程序
    WX_APP_ID: str = ""
    WX_APP_SECRET: str = ""

    model_config = {"env_file": ".env", "extra": "ignore"}


settings = Settings()
