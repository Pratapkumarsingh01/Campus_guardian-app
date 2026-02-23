"""
Application Configuration
"""

from pydantic_settings import BaseSettings
from typing import List
import os
from dotenv import load_dotenv

load_dotenv()


class Settings(BaseSettings):
    """Application settings"""
    
    # App Info
    APP_NAME: str = os.getenv("APP_NAME", "CampusGuardianX")
    APP_VERSION: str = os.getenv("APP_VERSION", "1.0.0")
    DEBUG: bool = os.getenv("DEBUG", "True").lower() == "true"
    API_V1_PREFIX: str = os.getenv("API_V1_PREFIX", "/api/v1")
    
    # Database
    MONGODB_URI: str = os.getenv("MONGODB_URI", "mongodb://localhost:27017/campusguardianx")
    DATABASE_NAME: str = "campusguardianx"
    
    # JWT
    JWT_SECRET: str = os.getenv("JWT_SECRET", "your-super-secret-jwt-key-change-this-in-production")
    JWT_ALGORITHM: str = os.getenv("JWT_ALGORITHM", "HS256")
    JWT_EXPIRATION_HOURS: int = int(os.getenv("JWT_EXPIRATION_HOURS", "24"))
    
    # ML
    YOLO_MODEL_PATH: str = os.getenv("YOLO_MODEL_PATH", "/app/ml/models/best.pt")
    
    # S3
    S3_ENDPOINT: str = os.getenv("S3_ENDPOINT", "https://s3.amazonaws.com")
    S3_ACCESS_KEY: str = os.getenv("S3_ACCESS_KEY", "")
    S3_SECRET_KEY: str = os.getenv("S3_SECRET_KEY", "")
    S3_BUCKET: str = os.getenv("S3_BUCKET", "campusguardianx-media")
    S3_REGION: str = os.getenv("S3_REGION", "us-east-1")
    
    # Firebase
    FIREBASE_SERVER_KEY: str = os.getenv("FIREBASE_SERVER_KEY", "")
    
    # Telegram
    TELEGRAM_BOT_TOKEN: str = os.getenv("TELEGRAM_BOT_TOKEN", "")
    TELEGRAM_CHAT_ID: str = os.getenv("TELEGRAM_CHAT_ID", "")
    
    # Redis
    REDIS_URL: str = os.getenv("REDIS_URL", "redis://localhost:6379/0")
    CELERY_BROKER_URL: str = os.getenv("CELERY_BROKER_URL", "redis://localhost:6379/0")
    CELERY_RESULT_BACKEND: str = os.getenv("CELERY_RESULT_BACKEND", "redis://localhost:6379/0")
    
    # CORS
    CORS_ORIGINS: List[str] = eval(os.getenv("CORS_ORIGINS", '["http://localhost:3000", "http://localhost:8080"]'))
    
    # Server
    HOST: str = os.getenv("HOST", "0.0.0.0")
    PORT: int = int(os.getenv("PORT", "8000"))
    
    # RTSP
    RTSP_TIMEOUT: int = int(os.getenv("RTSP_TIMEOUT", "30"))
    RTSP_RETRY_COUNT: int = int(os.getenv("RTSP_RETRY_COUNT", "3"))
    
    # Heatmap
    HEATMAP_DECAY_FACTOR: float = float(os.getenv("HEATMAP_DECAY_FACTOR", "0.95"))
    HEATMAP_TIME_BUCKET_MINUTES: int = int(os.getenv("HEATMAP_TIME_BUCKET_MINUTES", "15"))
    
    # Notifications
    ENABLE_FCM: bool = os.getenv("ENABLE_FCM", "True").lower() == "true"
    ENABLE_TELEGRAM: bool = os.getenv("ENABLE_TELEGRAM", "True").lower() == "true"
    ENABLE_WHATSAPP: bool = os.getenv("ENABLE_WHATSAPP", "False").lower() == "true"
    
    # WhatsApp (Twilio)
    TWILIO_ACCOUNT_SID: str = os.getenv("TWILIO_ACCOUNT_SID", "")
    TWILIO_AUTH_TOKEN: str = os.getenv("TWILIO_AUTH_TOKEN", "")
    TWILIO_WHATSAPP_NUMBER: str = os.getenv("TWILIO_WHATSAPP_NUMBER", "")
    
    class Config:
        case_sensitive = True


settings = Settings()

