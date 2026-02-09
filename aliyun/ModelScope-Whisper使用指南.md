# ModelScope Whisper-large-v3 使用指南

## 模型信息

| 属性 | 值 |
|------|------|
| 名称 | Whisper-large-v3 |
| 来源 | [ModelScope 通义实验室](https://modelscope.cn/models/iic/Whisper-large-v3/summary) |
| 任务 | 自动语音识别（ASR） |
| 框架 | PyTorch |
| 训练数据 | 680,000 小时 |
| 许可证 | Apache License 2.0 |

## 安装依赖

```bash
pip install modelscope
pip install funasr
```

## 基础使用

```python
from modelscope.pipelines import pipeline
from modelscope.utils.constant import Tasks

# 创建推理管道
inference_pipeline = pipeline(
    task=Tasks.auto_speech_recognition,
    model='iic/Whisper-large-v3',
    model_revision="v2.0.5"
)

# 识别音频文件
rec_result = inference_pipeline(input='你的音频文件.wav')
print(rec_result)
```

## 支持的输入格式

- wav 文件路径
- pcm 文件路径
- wav 文件 URL
- wav 二进制数据
- 已解析的 audio 音频
- wav.scp 文件（批量处理）

## 高级用法

### 指定语言（中文）

```python
rec_result = inference_pipeline(
    input='audio.wav',
    language='zh'
)
```

### PCM 格式输入（需指定采样率）

```python
rec_result = inference_pipeline(
    input='audio.pcm',
    fs=16000  # 采样率
)
```

### 批量处理（wav.scp）

```python
rec_result = inference_pipeline(
    input='audio.scp',
    output_dir='./output'  # 结果写入文件
)
```

## 完整示例：视频转文字

```python
from modelscope.pipelines import pipeline
from modelscope.utils.constant import Tasks

# 1. 先用 ffmpeg 提取音频（在终端执行）
# ffmpeg -i video.mp4 -vn -ar 16000 -ac 1 audio.wav

# 2. 创建 ASR 管道
asr = pipeline(
    task=Tasks.auto_speech_recognition,
    model='iic/Whisper-large-v3',
    model_revision="v2.0.5"
)

# 3. 识别
result = asr(input='audio.wav', language='zh')

# 4. 输出结果
print(result['text'])

# 5. 保存到文件
with open('transcript.txt', 'w', encoding='utf-8') as f:
    f.write(result['text'])
```

## 与 OpenAI Whisper 的区别

| 特性 | ModelScope Whisper | OpenAI Whisper |
|------|-------------------|----------------|
| 下载源 | 国内 ModelScope（快） | 国外 HuggingFace（可能慢） |
| 安装 | `pip install modelscope` | `pip install openai-whisper` |
| 中文优化 | 可搭配 FunASR 组件 | 原生支持 |
| 额外功能 | VAD、标点、语言模型 | 基础转录 |

## 注意事项

1. 首次运行会自动下载模型（约 3GB），下载到 `~/.cache/modelscope/`
2. 建议音频采样率为 16kHz，单声道
3. 32G 内存的 Mac Mini 4 运行无压力
4. 如果音频是 aac 格式，先用 ffmpeg 转为 wav：
   ```bash
   ffmpeg -i audio.aac -ar 16000 -ac 1 audio.wav
   ```
