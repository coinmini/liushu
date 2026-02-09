import os
import dashscope
from dashscope.audio.asr import Recognition, RecognitionCallback
from app.config import settings


class _NoopCallback(RecognitionCallback):
    """dashscope >= 1.25 要求必须传 callback，但同步 call 不会触发"""
    pass


# 支持的音频格式映射
_FORMAT_MAP = {"mp3": "mp3", "wav": "wav", "m4a": "m4a", "aac": "aac"}


def speech_to_text(audio_path: str) -> str:
    """语音转文字（Paraformer 实时识别，同步调用，自动检测音频格式）"""
    dashscope.api_key = settings.DASHSCOPE_API_KEY

    # 根据文件扩展名自动检测格式
    ext = os.path.splitext(audio_path)[1].lower().lstrip(".")
    audio_format = _FORMAT_MAP.get(ext, "wav")

    recognition = Recognition(
        model="paraformer-realtime-v2",
        callback=_NoopCallback(),
        format=audio_format,
        sample_rate=16000,
    )
    result = recognition.call(audio_path)

    if result.status_code != 200:
        raise Exception(f"ASR 识别失败: {result.message}")

    sentences = result.get_sentence()
    if not sentences:
        raise Exception("ASR 未识别到任何文字")

    return "".join(s.get("text", "") for s in sentences)
