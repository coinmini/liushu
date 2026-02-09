import uuid
from datetime import datetime
from sqlalchemy import Column, String, Text, Float, DateTime, ForeignKey
from sqlalchemy.dialects.postgresql import UUID
from sqlalchemy.orm import DeclarativeBase, relationship


class Base(DeclarativeBase):
    pass


class User(Base):
    __tablename__ = "users"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    phone = Column(String(20), unique=True, nullable=True, index=True)
    password_hash = Column(String(255), nullable=True)
    wx_openid = Column(String(64), unique=True, nullable=True, index=True)
    nickname = Column(String(50))
    created_at = Column(DateTime, default=datetime.now)
    updated_at = Column(DateTime, default=datetime.now, onupdate=datetime.now)

    messages = relationship("ChatMessage", back_populates="user")


class ChatMessage(Base):
    __tablename__ = "chat_messages"

    id = Column(UUID(as_uuid=True), primary_key=True, default=uuid.uuid4)
    user_id = Column(UUID(as_uuid=True), ForeignKey("users.id"), nullable=False, index=True)
    user_text = Column(Text)
    user_audio_url = Column(Text)
    answer_text = Column(Text)
    answer_audio_url = Column(Text)
    user_audio_duration = Column(Float)
    answer_audio_duration = Column(Float)
    audio_status = Column(String(20), default="done")
    created_at = Column(DateTime, default=datetime.now, index=True)

    user = relationship("User", back_populates="messages")
