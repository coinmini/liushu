import io
import os
import re
import time
import logging
import tempfile
from concurrent.futures import ThreadPoolExecutor, as_completed
import dashscope
from dashscope.audio.tts_v2 import SpeechSynthesizer
from pydub import AudioSegment
from app.config import settings

logger = logging.getLogger(__name__)

# 模块加载时设置 API Key，确保所有线程都能使用
dashscope.api_key = settings.DASHSCOPE_API_KEY

# 分段最大字符数（200字一段，最多5线程并行，账号并发额度10，QPS限制3）
_MAX_CHARS = 200
_MAX_WORKERS = 5
_REQUEST_INTERVAL = 0.35  # 每个请求间隔秒数，确保每秒不超过3个新请求


def _split_text(text: str) -> list:
    """将长文本按段落/句号拆分为多段，每段不超过 _MAX_CHARS 个汉字"""
    if len(text) <= _MAX_CHARS:
        return [text]

    # 按段落分割（连续换行）
    paragraphs = re.split(r'\n{2,}', text)

    segments = []
    current = ""

    for para in paragraphs:
        # 如果当前段落加上已有内容不超限，合并
        if len(current) + len(para) + 2 <= _MAX_CHARS:
            current = (current + "\n\n" + para) if current else para
        else:
            # 当前段保存
            if current:
                segments.append(current)

            # 如果单个段落就超限，按句号再拆
            if len(para) > _MAX_CHARS:
                sentences = re.split(r'([。！？；\n])', para)
                current = ""
                for i in range(0, len(sentences)):
                    piece = sentences[i]
                    if len(current) + len(piece) <= _MAX_CHARS:
                        current += piece
                    else:
                        if current:
                            segments.append(current)
                        current = piece
            else:
                current = para

    if current:
        segments.append(current)

    return segments


def _synthesize_one(text: str, delay: float = 0) -> bytes:
    """合成单段文本，返回音频 bytes。delay 用于错开请求避免 QPS 限流"""
    if delay > 0:
        time.sleep(delay)
    dashscope.api_key = settings.DASHSCOPE_API_KEY
    synthesizer = SpeechSynthesizer(
        model="cosyvoice-v2",
        voice=settings.COSYVOICE_CLONED_VOICE_ID,
    )
    return synthesizer.call(text)


def text_to_speech(text: str, output_path: str) -> str:
    """使用复刻声音合成语音，长文本分段并行合成，返回输出文件路径"""
    segments = _split_text(text)

    if len(segments) == 1:
        # 短文本直接合成
        audio = _synthesize_one(segments[0])
        with open(output_path, "wb") as f:
            f.write(audio)
        return output_path

    # 长文本：并行合成各段
    logger.info("TTS 分段合成: %d 段", len(segments))
    audio_parts = [None] * len(segments)

    with ThreadPoolExecutor(max_workers=min(len(segments), _MAX_WORKERS)) as executor:
        futures = {
            executor.submit(_synthesize_one, seg, i * _REQUEST_INTERVAL): i
            for i, seg in enumerate(segments)
        }
        for future in as_completed(futures):
            idx = futures[future]
            audio_parts[idx] = future.result()

    # 用 pydub 正确合并多段 MP3
    combined = AudioSegment.empty()
    for part in audio_parts:
        segment = AudioSegment.from_mp3(io.BytesIO(part))
        combined += segment

    combined.export(output_path, format="mp3")
    return output_path
