import uuid
import os
import logging
import tempfile
import traceback
import threading
from fastapi import APIRouter, UploadFile, HTTPException, Depends, Query
from pydantic import BaseModel
from sqlalchemy.orm import Session
from mutagen import File as MutagenFile

logger = logging.getLogger(__name__)

from app.services.asr_service import speech_to_text
from app.services.tts_service import text_to_speech
from app.services.rag_service import rag_answer
from app.services.oss_service import oss_service
from app.database import get_db, SessionLocal
from app.models import User, ChatMessage
from app.auth import get_current_user

router = APIRouter()


def _get_audio_duration(path: str) -> float:
    """获取音频文件时长（秒），失败返回 0"""
    try:
        audio = MutagenFile(path)
        if audio and audio.info:
            return round(audio.info.length, 1)
    except Exception:
        pass
    return 0


class TextChatRequest(BaseModel):
    text: str


def _synthesize_audio_background(
    msg_id: str,
    answer_text: str,
    user_audio_path: str = None,
    user_audio_ext: str = None,
):
    """后台线程：TTS 合成 + OSS 上传 + 更新数据库"""
    tmp_dir = tempfile.gettempdir()
    answer_audio_path = os.path.join(tmp_dir, f"{msg_id}_answer.mp3")

    db = SessionLocal()
    try:
        # 1. TTS 合成语音
        text_to_speech(answer_text, answer_audio_path)

        # 2. 获取回复语音时长
        answer_audio_duration = _get_audio_duration(answer_audio_path)

        # 3. 上传回复语音到 OSS
        answer_audio_url = None
        if oss_service.is_available:
            answer_audio_url = oss_service.upload_file(
                answer_audio_path, f"voice/{msg_id}_answer.mp3"
            )

        # 4. 上传用户语音到 OSS（如有）
        user_audio_url = None
        if user_audio_path and os.path.exists(user_audio_path) and oss_service.is_available:
            user_audio_url = oss_service.upload_file(
                user_audio_path, f"voice/{msg_id}_user{user_audio_ext}"
            )

        # 5. 更新数据库
        message = db.query(ChatMessage).filter(ChatMessage.id == uuid.UUID(msg_id)).first()
        if message:
            message.answer_audio_url = answer_audio_url
            message.answer_audio_duration = answer_audio_duration
            if user_audio_url:
                message.user_audio_url = user_audio_url
            message.audio_status = "done"
            db.commit()

        logger.info("音频合成完成: msg_id=%s, duration=%.1f", msg_id, answer_audio_duration)

    except Exception as e:
        logger.error("音频合成失败: msg_id=%s, %s\n%s", msg_id, str(e), traceback.format_exc())
        db.rollback()
        try:
            message = db.query(ChatMessage).filter(ChatMessage.id == uuid.UUID(msg_id)).first()
            if message:
                message.audio_status = "failed"
                db.commit()
        except Exception:
            db.rollback()
    finally:
        db.close()
        # 清理临时文件
        for path in [answer_audio_path, user_audio_path]:
            if path and os.path.exists(path):
                try:
                    os.remove(path)
                except Exception:
                    pass


@router.post("/voice-recognize")
async def voice_recognize(
    audio: UploadFile,
    user: User = Depends(get_current_user),
):
    """语音识别接口：接收音频 → ASR → 返回识别文字"""
    msg_id = str(uuid.uuid4())
    tmp_dir = tempfile.gettempdir()

    # 1. 保存用户语音到临时目录
    ext = os.path.splitext(audio.filename or "")[1] or ".wav"
    audio_path = os.path.join(tmp_dir, f"{msg_id}_user{ext}")
    with open(audio_path, "wb") as f:
        f.write(await audio.read())

    try:
        # 2. ASR 语音转文字
        user_text = speech_to_text(audio_path)

        # 3. 获取用户语音时长
        user_audio_duration = _get_audio_duration(audio_path)

        return {
            "msg_id": msg_id,
            "user_text": user_text,
            "user_audio_duration": user_audio_duration,
        }

    except Exception as e:
        logger.error("语音识别异常: %s\n%s", str(e), traceback.format_exc())
        if os.path.exists(audio_path):
            os.remove(audio_path)
        raise HTTPException(status_code=500, detail=str(e))


class VoiceAnswerRequest(BaseModel):
    msg_id: str
    user_text: str
    user_audio_duration: float = 0


@router.post("/voice-answer")
async def voice_answer(
    body: VoiceAnswerRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """语音问答接口：接收识别文字 → RAG → 立即返回文字 → 后台 TTS"""
    msg_id = body.msg_id
    user_text = body.user_text
    tmp_dir = tempfile.gettempdir()

    # 查找临时音频文件（voice-recognize 阶段保存的）
    user_audio_path = None
    user_audio_ext = None
    for ext in [".mp3", ".wav", ".m4a", ".aac"]:
        path = os.path.join(tmp_dir, f"{msg_id}_user{ext}")
        if os.path.exists(path):
            user_audio_path = path
            user_audio_ext = ext
            break

    try:
        # 1. 百炼 RAG 智能问答
        rag_result = rag_answer(user_text)
        answer_text = rag_result["text"]

        # 2. 立即保存到数据库（audio_status=pending）
        message = ChatMessage(
            id=uuid.UUID(msg_id),
            user_id=user.id,
            user_text=user_text,
            answer_text=answer_text,
            user_audio_duration=body.user_audio_duration,
            audio_status="pending",
        )
        db.add(message)
        db.commit()

        # 3. 启动后台线程合成音频
        thread = threading.Thread(
            target=_synthesize_audio_background,
            args=(msg_id, answer_text, user_audio_path, user_audio_ext),
            daemon=True,
        )
        thread.start()

        # 4. 立即返回文字结果
        return {
            "msg_id": msg_id,
            "user_text": user_text,
            "answer_text": answer_text,
            "user_audio_duration": body.user_audio_duration,
            "audio_status": "pending",
        }

    except Exception as e:
        logger.error("接口异常: %s\n%s", str(e), traceback.format_exc())
        db.rollback()
        if user_audio_path and os.path.exists(user_audio_path):
            os.remove(user_audio_path)
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/voice")
async def voice_chat(
    audio: UploadFile,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """语音聊天接口（兼容旧版）：接收音频 → ASR → RAG → 立即返回文字 → 后台 TTS"""
    msg_id = str(uuid.uuid4())
    tmp_dir = tempfile.gettempdir()

    # 1. 保存用户语音到临时目录
    ext = os.path.splitext(audio.filename or "")[1] or ".wav"
    audio_path = os.path.join(tmp_dir, f"{msg_id}_user{ext}")
    with open(audio_path, "wb") as f:
        f.write(await audio.read())

    try:
        # 2. ASR 语音转文字
        user_text = speech_to_text(audio_path)

        # 3. 获取用户语音时长
        user_audio_duration = _get_audio_duration(audio_path)

        # 4. 百炼 RAG 智能问答
        rag_result = rag_answer(user_text)
        answer_text = rag_result["text"]

        # 5. 立即保存到数据库（audio_status=pending）
        message = ChatMessage(
            id=uuid.UUID(msg_id),
            user_id=user.id,
            user_text=user_text,
            answer_text=answer_text,
            user_audio_duration=user_audio_duration,
            audio_status="pending",
        )
        db.add(message)
        db.commit()

        # 6. 启动后台线程合成音频
        thread = threading.Thread(
            target=_synthesize_audio_background,
            args=(msg_id, answer_text, audio_path, ext),
            daemon=True,
        )
        thread.start()

        # 7. 立即返回文字结果
        return {
            "msg_id": msg_id,
            "user_text": user_text,
            "answer_text": answer_text,
            "user_audio_duration": user_audio_duration,
            "audio_status": "pending",
        }

    except Exception as e:
        logger.error("接口异常: %s\n%s", str(e), traceback.format_exc())
        db.rollback()
        # 清理临时文件
        if os.path.exists(audio_path):
            os.remove(audio_path)
        raise HTTPException(status_code=500, detail=str(e))


@router.post("/text")
async def text_chat(
    body: TextChatRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """文字聊天接口：接收文字 → RAG → 立即返回文字 → 后台 TTS"""
    msg_id = str(uuid.uuid4())
    user_text = body.text.strip()

    if not user_text:
        raise HTTPException(status_code=400, detail="文字内容不能为空")

    try:
        # 1. 百炼 RAG 智能问答
        rag_result = rag_answer(user_text)
        answer_text = rag_result["text"]

        # 2. 立即保存到数据库（audio_status=pending）
        message = ChatMessage(
            id=uuid.UUID(msg_id),
            user_id=user.id,
            user_text=user_text,
            answer_text=answer_text,
            audio_status="pending",
        )
        db.add(message)
        db.commit()

        # 3. 启动后台线程合成音频
        thread = threading.Thread(
            target=_synthesize_audio_background,
            args=(msg_id, answer_text),
            daemon=True,
        )
        thread.start()

        # 4. 立即返回文字结果
        return {
            "msg_id": msg_id,
            "user_text": user_text,
            "answer_text": answer_text,
            "audio_status": "pending",
        }

    except Exception as e:
        logger.error("接口异常: %s\n%s", str(e), traceback.format_exc())
        db.rollback()
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/audio-status/{msg_id}")
def audio_status(
    msg_id: str,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """查询音频合成状态"""
    message = (
        db.query(ChatMessage)
        .filter(ChatMessage.id == uuid.UUID(msg_id), ChatMessage.user_id == user.id)
        .first()
    )
    if not message:
        raise HTTPException(status_code=404, detail="消息不存在")

    return {
        "status": message.audio_status or "done",
        "answer_audio_url": message.answer_audio_url,
        "answer_audio_duration": message.answer_audio_duration or 0,
        "user_audio_url": message.user_audio_url,
    }


@router.get("/history")
def chat_history(
    page: int = Query(1, ge=1),
    size: int = Query(20, ge=1, le=100),
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    """获取当前用户的聊天记录"""
    total = db.query(ChatMessage).filter(ChatMessage.user_id == user.id).count()

    messages = (
        db.query(ChatMessage)
        .filter(ChatMessage.user_id == user.id)
        .order_by(ChatMessage.created_at.desc())
        .offset((page - 1) * size)
        .limit(size)
        .all()
    )

    return {
        "messages": [
            {
                "id": str(m.id),
                "user_text": m.user_text,
                "user_audio_url": m.user_audio_url,
                "answer_text": m.answer_text,
                "answer_audio_url": m.answer_audio_url,
                "user_audio_duration": m.user_audio_duration or 0,
                "answer_audio_duration": m.answer_audio_duration or 0,
                "audio_status": m.audio_status or "done",
                "created_at": m.created_at.isoformat() if m.created_at else None,
            }
            for m in messages
        ],
        "total": total,
    }
