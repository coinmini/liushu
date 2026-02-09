"""
声音复刻脚本
用法：python scripts/clone_voice.py

流程：
1. 上传音频文件到 OSS
2. 调用 CosyVoice 声音复刻 API
3. 输出 voice_id，手动填入 .env
"""
import os
import sys

# 添加项目根目录到 path
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from dotenv import load_dotenv
load_dotenv()

import dashscope
from dashscope.audio.tts_v2 import VoiceEnrollmentService
from app.services.oss_service import oss_service

# 配置
AUDIO_FILE = os.path.join(
    os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))),
    "VtoV.aac"
)
OSS_KEY = "voice_clone/VtoV.aac"

dashscope.api_key = os.getenv("DASHSCOPE_API_KEY")


def main():
    # 1. 检查音频文件
    if not os.path.exists(AUDIO_FILE):
        print(f"音频文件不存在: {AUDIO_FILE}")
        return

    file_size = os.path.getsize(AUDIO_FILE) / 1024 / 1024
    print(f"音频文件: {AUDIO_FILE} ({file_size:.1f} MB)")

    # 2. 上传到 OSS
    if not oss_service.is_available:
        print("OSS 未配置，请检查 .env 文件")
        return

    print(f"正在上传到 OSS: {OSS_KEY} ...")
    audio_url = oss_service.upload_file(AUDIO_FILE, OSS_KEY)
    print(f"上传成功: {audio_url}")

    # 3. 调用声音复刻
    print("\n正在创建复刻音色...")
    service = VoiceEnrollmentService()

    voice_id = service.create_voice(
        target_model="cosyvoice-v2",
        prefix="liuwei",
        url=audio_url,
        language_hints=["zh"],
    )

    print(f"\n复刻成功！voice_id: {voice_id}")
    print(f"\n请将以下内容填入 backend/.env:")
    print(f"COSYVOICE_CLONED_VOICE_ID={voice_id}")

    # 4. 查看音色列表
    print("\n当前音色列表:")
    voices = service.list_voices(prefix="liuwei", page_index=0, page_size=10)
    print(voices)


if __name__ == "__main__":
    main()
