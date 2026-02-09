# DashScope 语音合成 API 文档

## 概述

DashScope 语音合成服务基于通义语音大模型（CosyVoice），可将文本转换为自然语音。支持多种音色、多种调用方式，适用于各类语音合成场景。

### 支持的模型

- `cosyvoice-v3-flash`: 快速合成模型
- `cosyvoice-v3-plus`: 增强合成模型
- `cosyvoice-v2`: 标准合成模型

### 文本长度限制

| 调用方式 | 单次发送限制 | 累计发送限制 |
|----------|--------------|--------------|
| 非流式调用 | ≤ 2000 字符 | - |
| 单向流式调用 | ≤ 2000 字符 | - |
| 双向流式调用 | ≤ 2000 字符 | ≤ 20 万字符 |

### 字符计算规则

- 汉字（简/繁体、日文汉字、韩文汉字）：2 个字符
- 其他字符（标点、字母、数字、假名等）：1 个字符
- SSML 标签内容不计入文本长度

**示例：**
- `"你好"` → 2+2 = 4 字符
- `"中A文123"` → 2+1+2+1+1+1 = 8 字符
- `"<speak>你好</speak>"` → 2+2 = 4 字符（SSML标签不计）

## 前置条件

- 已获取并配置 API Key 到环境变量
- 安装 DashScope SDK（版本 ≥ 1.23.4，使用 SSML 功能时）

```bash
pip install -U dashscope
```

---

## 调用方式

### 1. 非流式调用

阻塞式调用，一次性发送完整文本，直接返回完整音频。适合短文本语音合成场景。

> **注意：** 每次调用 `call` 方法前，需要重新初始化 `SpeechSynthesizer` 实例。

```python
# coding=utf-8

import dashscope
from dashscope.audio.tts_v2 import *

# 若没有将API Key配置到环境变量中，需将your-api-key替换为自己的API Key
# dashscope.api_key = "your-api-key"

# 模型
model = "cosyvoice-v3-flash"
# 音色
voice = "longanyang"

# 实例化SpeechSynthesizer，并在构造方法中传入模型（model）、音色（voice）等请求参数
synthesizer = SpeechSynthesizer(model=model, voice=voice)
# 发送待合成文本，获取二进制音频
audio = synthesizer.call("今天天气怎么样？")
# 首次发送文本时需建立 WebSocket 连接，因此首包延迟会包含连接建立的耗时
print('[Metric] requestId为：{}，首包延迟为：{}毫秒'.format(
    synthesizer.get_last_request_id(),
    synthesizer.get_first_package_delay()))

# 将音频保存至本地
with open('output.mp3', 'wb') as f:
    f.write(audio)
```

---

### 2. 单向流式调用

非阻塞式调用，一次性发送完整文本，通过回调函数接收音频数据（可能分片）。适用于对实时性要求高的短文本语音合成场景。

> **注意：** 每次调用 `call` 方法前，需要重新初始化 `SpeechSynthesizer` 实例。

```python
# coding=utf-8

import dashscope
from dashscope.audio.tts_v2 import *

from datetime import datetime

def get_timestamp():
    now = datetime.now()
    formatted_timestamp = now.strftime("[%Y-%m-%d %H:%M:%S.%f]")
    return formatted_timestamp

# 若没有将API Key配置到环境变量中，需将your-api-key替换为自己的API Key
# dashscope.api_key = "your-api-key"

# 模型
model = "cosyvoice-v3-flash"
# 音色
voice = "longanyang"


# 定义回调接口
class Callback(ResultCallback):
    _player = None
    _stream = None

    def on_open(self):
        self.file = open("output.mp3", "wb")
        print("连接建立：" + get_timestamp())

    def on_complete(self):
        print("语音合成完成，所有合成结果已被接收：" + get_timestamp())
        # 当任务完成（on_complete 回调触发）后，才可调用 get_first_package_delay 获取延迟
        # 首次发送文本时需建立 WebSocket 连接，因此首包延迟会包含连接建立的耗时
        print('[Metric] requestId为：{}，首包延迟为：{}毫秒'.format(
            synthesizer.get_last_request_id(),
            synthesizer.get_first_package_delay()))

    def on_error(self, message: str):
        print(f"语音合成出现异常：{message}")

    def on_close(self):
        print("连接关闭：" + get_timestamp())
        self.file.close()

    def on_event(self, message):
        pass

    def on_data(self, data: bytes) -> None:
        print(get_timestamp() + " 二进制音频长度为：" + str(len(data)))
        self.file.write(data)


callback = Callback()

# 实例化SpeechSynthesizer，并在构造方法中传入模型（model）、音色（voice）等请求参数
synthesizer = SpeechSynthesizer(
    model=model,
    voice=voice,
    callback=callback,
)

# 发送待合成文本，在回调接口的on_data方法中实时获取二进制音频
synthesizer.call("今天天气怎么样？")
```

---

### 3. 双向流式调用

非阻塞式调用，可分多次发送文本片段，通过回调函数实时接收增量合成的音频流。适合实时性要求高的长文本语音合成场景，特别适用于配合 LLM 流式输出进行语音合成。

**注意事项：**
- 发送文本片段的间隔不得超过 23 秒，否则触发超时异常
- 若无待发送文本，需及时调用 `streaming_complete` 结束任务
- 务必确保调用 `streaming_complete` 方法，否则结尾部分的文本无法成功转换为语音

```python
# coding=utf-8
#
# pyaudio安装说明：
# macOS: brew install portaudio && pip install pyaudio
# Debian/Ubuntu: sudo apt-get install python-pyaudio python3-pyaudio 或 pip install pyaudio
# CentOS: sudo yum install -y portaudio portaudio-devel && pip install pyaudio
# Windows: python -m pip install pyaudio

import time
import pyaudio
import dashscope
from dashscope.api_entities.dashscope_response import SpeechSynthesisResponse
from dashscope.audio.tts_v2 import *

from datetime import datetime

def get_timestamp():
    now = datetime.now()
    formatted_timestamp = now.strftime("[%Y-%m-%d %H:%M:%S.%f]")
    return formatted_timestamp

# 若没有将API Key配置到环境变量中，需将your-api-key替换为自己的API Key
# dashscope.api_key = "your-api-key"

# 模型
model = "cosyvoice-v3-flash"
# 音色
voice = "longanyang"


# 定义回调接口
class Callback(ResultCallback):
    _player = None
    _stream = None

    def on_open(self):
        print("连接建立：" + get_timestamp())
        self._player = pyaudio.PyAudio()
        self._stream = self._player.open(
            format=pyaudio.paInt16, channels=1, rate=22050, output=True
        )

    def on_complete(self):
        print("语音合成完成，所有合成结果已被接收：" + get_timestamp())

    def on_error(self, message: str):
        print(f"语音合成出现异常：{message}")

    def on_close(self):
        print("连接关闭：" + get_timestamp())
        # 停止播放器
        self._stream.stop_stream()
        self._stream.close()
        self._player.terminate()

    def on_event(self, message):
        pass

    def on_data(self, data: bytes) -> None:
        print(get_timestamp() + " 二进制音频长度为：" + str(len(data)))
        self._stream.write(data)


callback = Callback()

test_text = [
    "流式文本语音合成SDK，",
    "可以将输入的文本",
    "合成为语音二进制数据，",
    "相比于非流式语音合成，",
    "流式合成的优势在于实时性",
    "更强。用户在输入文本的同时",
    "可以听到接近同步的语音输出，",
    "极大地提升了交互体验，",
    "减少了用户等待时间。",
    "适用于调用大规模",
    "语言模型（LLM），以",
    "流式输入文本的方式",
    "进行语音合成的场景。",
]

# 实例化SpeechSynthesizer，并在构造方法中传入模型（model）、音色（voice）等请求参数
synthesizer = SpeechSynthesizer(
    model=model,
    voice=voice,
    format=AudioFormat.PCM_22050HZ_MONO_16BIT,
    callback=callback,
)


# 流式发送待合成文本。在回调接口的on_data方法中实时获取二进制音频
for text in test_text:
    synthesizer.streaming_call(text)
    time.sleep(0.1)
# 结束流式语音合成
synthesizer.streaming_complete()

# 首次发送文本时需建立 WebSocket 连接，因此首包延迟会包含连接建立的耗时
print('[Metric] requestId为：{}，首包延迟为：{}毫秒'.format(
    synthesizer.get_last_request_id(),
    synthesizer.get_first_package_delay()))
```

---

## 请求参数详解

### model (必选)

- **类型**: string
- **说明**: 模型名称
- **可选值**: `cosyvoice-v3-flash`、`cosyvoice-v3-plus`、`cosyvoice-v2`

### voice (必选)

- **类型**: string
- **说明**: 音色名称
- **示例**: `longanyang`
- **获取方式**: 请参见官方音色列表

### callback (可选)

- **类型**: ResultCallback
- **说明**: 回调接口，用于流式调用时接收合成结果
- **回调方法**:
  - `on_open()`: 连接建立时触发
  - `on_data(data: bytes)`: 接收到音频数据时触发
  - `on_complete()`: 合成完成时触发
  - `on_error(message: str)`: 发生错误时触发
  - `on_close()`: 连接关闭时触发
  - `on_event(message)`: 接收到事件时触发

### format (可选)

- **类型**: AudioFormat
- **说明**: 输出音频格式
- **可选值**:
  - `AudioFormat.MP3`（默认）
  - `AudioFormat.PCM_22050HZ_MONO_16BIT`
  - 其他支持的格式请参见官方文档

---

## SpeechSynthesizer 类方法

### call(text: str) -> bytes

- **说明**: 非流式/单向流式调用，发送完整文本进行语音合成
- **参数**: `text` - 待合成的文本（≤ 2000 字符）
- **返回**: 二进制音频数据（非流式调用）或 None（单向流式调用，通过回调获取）
- **注意**: 每次调用前需重新初始化 SpeechSynthesizer 实例

### streaming_call(text: str)

- **说明**: 双向流式调用，发送文本片段进行增量合成
- **参数**: `text` - 待合成的文本片段（≤ 2000 字符）
- **注意**: 发送间隔不得超过 23 秒

### streaming_complete()

- **说明**: 结束双向流式语音合成
- **特性**: 阻塞当前线程，直到 `on_complete` 或 `on_error` 回调触发
- **注意**: 务必调用此方法，否则结尾文本无法转换为语音

### get_last_request_id() -> str

- **说明**: 获取最近一次请求的 ID

### get_first_package_delay() -> int

- **说明**: 获取首包延迟（毫秒）
- **注意**: 首次发送时包含 WebSocket 连接建立的耗时

---

## SSML 支持说明

SSML（Speech Synthesis Markup Language，语音合成标记语言）功能仅适用于以下条件：

- **支持模型**: `cosyvoice-v3-flash`、`cosyvoice-v3-plus`、`cosyvoice-v2`（复刻音色）
- **SDK 版本**: DashScope SDK ≥ 1.23.4
- **调用方式**: 仅支持非流式调用和单向流式调用（`call` 方法），不支持双向流式调用（`streaming_call` 方法）

使用方法与普通语音合成一致，将包含 SSML 的文本传入 `call` 方法即可。

---

## 数学表达式支持说明

当前数学表达式解析功能仅适用于 `cosyvoice-v2`、`cosyvoice-v3-flash` 和 `cosyvoice-v3-plus` 模型，支持识别中小学常见的数学表达式，包括但不限于基础运算、代数、几何等内容。

详情请参见官方 LaTeX 公式转语音文档。

---

## 更多资源

- 阿里云百炼 - 通义语音大模型开发示例代码：https://github.com/aliyun/alibabacloud-bailian-speech-demo
