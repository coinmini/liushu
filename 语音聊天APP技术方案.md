# 语音聊天 APP 技术方案

## 一、项目概述

AI 语音聊天 APP，交互方式类似微信语音消息：用户按住录音发送语音，APP 识别后通过 RAG 模型回答问题，回答以语音消息形式返回，用户点击播放。

### 核心流程

```
用户按住录音 → 松手发送
       │
       ▼
  ASR 语音转文字 → 显示文字气泡
       │
       ▼
  RAG 模型生成回答 → 显示文字气泡
       │
       ▼
  TTS 文字转语音 → 生成语音消息条（可点击播放）
```

---

## 二、系统架构

```
┌─────────────────────┐
│    Flutter APP       │
│                     │
│  · 录音 & 播放      │
│  · 聊天 UI          │
│  · 语音消息管理      │
└─────────┬───────────┘
          │ HTTP API
┌─────────▼───────────┐
│   FastAPI 后端       │
│                     │
│  · 接收语音文件      │
│  · 调用 FunASR 识别  │
│  · 调用 RAG 问答     │
│  · 调用 TTS 合成     │
│  · 返回结果          │
└─────────┬───────────┘
          │
┌─────────▼───────────┐
│     云服务           │
│                     │
│  · 阿里云百炼 Fun-ASR │
│  · 阿里云百炼 RAG     │
│  · 阿里云 CosyVoice  │
│  · 阿里云 OSS        │
│  · PostgreSQL        │
└─────────────────────┘
```

---

## 三、技术选型

| 环节 | 技术方案 | 说明 | 参考费用 |
|------|---------|------|---------|
| **前端** | Flutter | 跨平台（iOS / Android / HarmonyOS） | 免费 |
| **后端** | Python FastAPI | 异步框架，生态好 | 免费 |
| **ASR** | 阿里云百炼 Fun-ASR API | 云端调用，中文识别效果好，开发简单 | 按调用量计费 |
| **RAG** | 阿里云百炼智能体应用（知识库 + LLM） | 免费托管，无需自建向量库 | 免费 |
| **TTS** | 阿里云 CosyVoice | 支持声音复刻，音质自然 | 按字符数计费 |
| **文件存储** | 阿里云 OSS | 存储语音文件（用户录音 + AI 回复） | 按存储量计费 |
| **数据库** | PostgreSQL（本地 `voice_chat` 库） | 存储聊天记录、用户信息 | 免费（本地） |

---

## 四、核心模块设计

### 4.1 录音模块（Flutter 端）

使用 `record` 插件录音，生成 m4a/wav 文件。

```yaml
# pubspec.yaml
dependencies:
  record: ^5.1.0
  audioplayers: ^6.0.0
```

```dart
import 'package:record/record.dart';

final recorder = AudioRecorder();

// 开始录音
await recorder.start(
  const RecordConfig(encoder: AudioEncoder.aacLc),
  path: tempPath,
);

// 停止录音，获取文件路径
final path = await recorder.stop();
```

### 4.2 ASR 语音识别（阿里云百炼 Fun-ASR API）

起步阶段使用云端 API，无需部署模型。

```python
# pip install dashscope

import dashscope
from dashscope.audio.asr import Recognition

dashscope.api_key = "<your_dashscope_api_key>"

def speech_to_text(audio_path: str) -> str:
    """语音转文字（非流式，适合语音消息场景）"""
    recognition = Recognition(
        model="paraformer-realtime-v2",
        format="wav",
        sample_rate=16000,
    )
    result = recognition.call(audio_path)
    return result.output["sentence"]["text"]
```

> **后期优化**：量大后可切换为 FunASR 本地部署（`pip install funasr modelscope`），模型一样，完全免费。

### 4.3 RAG 智能问答（阿里云百炼智能体应用）

使用阿里云百炼智能体应用，知识库托管在百炼平台，无需自建向量库。

详细 API 参考 [aliyun/RAG智能问答技术文档.md](aliyun/RAG智能问答技术文档.md)。

```python
# pip install -U dashscope

import os
from http import HTTPStatus
from dashscope import Application

BAILIAN_APP_ID = os.getenv("BAILIAN_APP_ID", "<your_app_id>")

def rag_answer(question: str, session_id: str = None) -> dict:
    """调用百炼智能体应用问答（知识库检索 + LLM 生成一体化）"""
    kwargs = {
        "api_key": os.getenv("DASHSCOPE_API_KEY"),
        "app_id": BAILIAN_APP_ID,
        "prompt": question,
    }
    if session_id:
        kwargs["session_id"] = session_id

    response = Application.call(**kwargs)

    if response.status_code != HTTPStatus.OK:
        raise Exception(f"百炼调用失败: {response.message}")

    return {
        "text": response.output.text,
        "session_id": response.output.session_id,
    }
```

> **说明**：百炼智能体应用封装了知识库检索 + LLM 生成的完整 RAG 流程，只需在百炼控制台创建应用并关联知识库，代码中直接调用 `Application.call()` 即可。支持多轮对话（通过 `session_id`）。

### 4.4 TTS 语音合成（CosyVoice 声音复刻）

使用 CosyVoice 声音复刻功能，先用一段真人语音复刻出专属音色，之后所有 RAG 回复都用这个复刻声音播放。

详细 API 参考 [aliyun/LLM_dashScope_voice.md](aliyun/LLM_dashScope_voice.md)。

#### 步骤一：声音复刻（一次性操作）

通过 Python API 上传音频样本，创建复刻音色，获得 `voice_id`。

```python
# pip install dashscope

from dashscope.audio.tts_v2 import VoiceCloneService

service = VoiceCloneService()

# 1. 上传音频创建复刻音色
voice_id = service.create_voice(
    target_model="cosyvoice-v2",       # 必须和后续合成用的模型一致
    prefix="myvoice",                   # 音色名称前缀（小写字母+数字，≤10字符）
    url="https://your-oss-bucket.oss-cn-beijing.aliyuncs.com/sample.wav",  # 音频文件公网URL
    language_hints=["zh"],              # 语种
)

print(f"复刻成功！voice_id: {voice_id}")
# 输出类似：cosyvoice-myvoice-a1b2c3

# 2. 查看已有音色列表
voices = service.list_voices(prefix="myvoice", page_index=0, page_size=10)
print(voices)
```

**音频样本要求**：

| 项目 | 要求 |
|------|------|
| 格式 | WAV (16bit) / MP3 / M4A |
| 时长 | 推荐 10~20 秒，最长 60 秒 |
| 文件大小 | ≤ 10 MB |
| 采样率 | ≥ 16 kHz |
| 内容 | 至少 5 秒连续清晰朗读，无背景音乐/噪音 |

> **注意**：`target_model` 必须和步骤二中合成用的模型一致，否则合成会失败。音色创建后有审核过程，状态变为 `OK` 后才能使用。拿到 `voice_id` 后存到 `.env` 文件的 `COSYVOICE_CLONED_VOICE_ID` 即可。

#### 步骤二：使用复刻声音合成语音

```python
import os
import dashscope
from dashscope.audio.tts_v2 import SpeechSynthesizer

# 复刻后的声音 ID，从环境变量读取
CLONED_VOICE_ID = os.getenv("COSYVOICE_CLONED_VOICE_ID", "<your_cloned_voice_id>")

def text_to_speech(text: str, output_path: str):
    """使用复刻声音合成语音"""
    synthesizer = SpeechSynthesizer(
        model="cosyvoice-v2",
        voice=CLONED_VOICE_ID,
    )
    audio = synthesizer.call(text)
    with open(output_path, "wb") as f:
        f.write(audio)
```

> **说明**：声音复刻音色支持 `cosyvoice-v2`、`cosyvoice-v3-flash`、`cosyvoice-v3-plus` 模型。复刻声音的 `voice_id` 由阿里云生成，每次合成都需要通过 API 调用云端推理。

### 4.5 消息处理完整流程

```python
from fastapi import FastAPI, UploadFile
import uuid

app = FastAPI()

@app.post("/api/chat/voice")
async def voice_chat(audio: UploadFile):
    msg_id = str(uuid.uuid4())

    # 1. 保存用户语音到本地临时目录
    audio_path = f"/tmp/{msg_id}_user.m4a"
    with open(audio_path, "wb") as f:
        f.write(await audio.read())

    # 2. FunASR 语音转文字
    user_text = speech_to_text(audio_path)

    # 3. 上传用户语音到 OSS
    user_audio_url = await upload_to_oss(audio_path, f"voice/{msg_id}_user.m4a")

    # 4. 百炼 RAG 智能问答（知识库检索 + LLM 生成一体化）
    rag_result = rag_answer(user_text)
    answer_text = rag_result["text"]

    # 5. TTS 合成语音
    answer_audio_path = f"/tmp/{msg_id}_answer.mp3"
    text_to_speech(answer_text, answer_audio_path)
    answer_audio_url = await upload_to_oss(answer_audio_path, f"voice/{msg_id}_answer.mp3")

    # 6. 保存聊天记录到数据库
    await save_message(msg_id, user_text, user_audio_url, answer_text, answer_audio_url)

    # 7. 返回结果
    return {
        "user_text": user_text,
        "answer_text": answer_text,
        "answer_audio_url": answer_audio_url,
    }
```

---

## 五、API 接口设计

### 5.1 用户注册 / 登录

```
POST /api/auth/register
Content-Type: application/json

请求：
{
    "phone": "13800138000",
    "password": "your_password",
    "nickname": "用户昵称"
}

响应：
{
    "user_id": "uuid",
    "token": "jwt_token"
}
```

```
POST /api/auth/login
Content-Type: application/json

请求：
{
    "phone": "13800138000",
    "password": "your_password"
}

响应：
{
    "user_id": "uuid",
    "token": "jwt_token"
}
```

> **说明**：MVP 阶段使用手机号 + 密码登录，JWT Token 鉴权。后续可扩展短信验证码登录。

### 5.2 发送语音消息

```
POST /api/chat/voice
Content-Type: multipart/form-data

请求：
  audio: 音频文件（m4a/wav）

响应：
{
    "user_text": "明天天气怎么样",
    "answer_text": "明天北京晴天，最高温度 25°C",
    "answer_audio_url": "https://oss.example.com/voice/xxx_answer.mp3"
}
```

### 5.3 获取聊天记录

```
GET /api/chat/history?page=1&size=20

响应：
{
    "messages": [
        {
            "id": "uuid",
            "user_text": "明天天气怎么样",
            "user_audio_url": "https://...",
            "answer_text": "明天北京晴天...",
            "answer_audio_url": "https://...",
            "created_at": "2026-02-06T18:00:00"
        }
    ],
    "total": 100
}
```

---

## 六、数据库设计

### 用户表

```sql
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    phone VARCHAR(20) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    nickname VARCHAR(50),
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX idx_users_phone ON users(phone);
```

### 聊天消息表

```sql
CREATE TABLE chat_messages (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES users(id),
    user_text TEXT,
    user_audio_url TEXT,
    answer_text TEXT,
    answer_audio_url TEXT,
    audio_duration FLOAT,
    created_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX idx_chat_user_id ON chat_messages(user_id);
CREATE INDEX idx_chat_created_at ON chat_messages(created_at DESC);
```

> **说明**：知识库托管在阿里云百炼平台，无需本地建表。

---

## 七、聊天 UI 设计

```
┌──────────────────────────────┐
│  AI 助手                  ···│
├──────────────────────────────┤
│                              │
│            🔊 0:03  ◀── 用户语音
│   识别：明天天气怎么样        │
│                              │
│  明天北京晴天，25°C ──▶      │  AI 文字
│  🔊 0:05            ──▶      │  AI 语音（点击播放）
│                              │
│            🔊 0:04  ◀── 用户语音
│   识别：那后天呢              │
│                              │
│  后天多云，22°C     ──▶      │
│  🔊 0:04            ──▶      │
│                              │
├──────────────────────────────┤
│     ┌──────────────────┐     │
│     │   按住 说话       │     │
│     └──────────────────┘     │
└──────────────────────────────┘
```

---

## 八、开发计划

| 阶段 | 内容 | 预期产出 |
|------|------|---------|
| **第一阶段** | 后端核心链路 | FastAPI + ASR + TTS 接口跑通，声音复刻 |
| **第二阶段** | RAG + 用户系统 | 百炼智能体应用对接 + 用户注册登录 |
| **第三阶段** | Flutter 客户端 | 录音、聊天 UI、语音播放、登录页 |
| **第四阶段** | 联调 & 优化 | 前后端对接，OSS 存储，响应速度优化 |
| **第五阶段** | 上线 | 部署、多用户支持、知识库内容完善 |

---

## 九、环境配置

### 后端依赖

```bash
pip install fastapi uvicorn dashscope python-multipart oss2 \
    psycopg2-binary sqlalchemy pyjwt passlib[bcrypt]
```

### 启动服务

```bash
uvicorn main:app --host 0.0.0.0 --port 8000
```

### 环境变量（`.env`）

```
# DashScope API（ASR + TTS + 百炼智能体应用）
DASHSCOPE_API_KEY=<your_dashscope_api_key>

# 百炼 RAG 智能体应用
BAILIAN_APP_ID=<your_bailian_app_id>

# CosyVoice 声音复刻
COSYVOICE_CLONED_VOICE_ID=<your_cloned_voice_id>

# 阿里云 OSS
OSS_ACCESS_KEY=<your_access_key>
OSS_ACCESS_SECRET=<your_access_secret>
OSS_BUCKET=<your_bucket_name>
OSS_ENDPOINT=<your_oss_endpoint>

# 数据库
DATABASE_URL=postgresql://bolin@localhost:5432/voice_chat

# JWT 鉴权
JWT_SECRET=<your_jwt_secret>
```

---

## 十、相关文档

| 文档 | 说明 |
|------|------|
| [aliyun/LLM_dashScope_voice.md](aliyun/LLM_dashScope_voice.md) | CosyVoice TTS 语音合成 API 详细文档 |
| [aliyun/LLM_dashScope_chat.md](aliyun/LLM_dashScope_chat.md) | 通义千问大模型 Chat API 文档 |
| [aliyun/RAG智能问答技术文档.md](aliyun/RAG智能问答技术文档.md) | 阿里云百炼 RAG 知识库 + 智能体应用完整方案 |
| [aliyun/阿里云OSS使用说明.md](aliyun/阿里云OSS使用说明.md) | OSS 文件存储配置与使用 |
| [aliyun/ModelScope-Whisper使用指南.md](aliyun/ModelScope-Whisper使用指南.md) | ModelScope Whisper 语音识别指南 |
