# AI 语音聊天 APP 开发笔记

## 项目概述

Flutter 客户端 + FastAPI 后端的中医智能语音问答系统。
用户按住说话 → ASR 语音转文字 → RAG 知识库问答 → TTS 语音合成 → 播放回复。

### 技术栈

| 层 | 技术 |
|---|---|
| 前端 | Flutter (iOS/Android) + Provider 状态管理 |
| 后端 | FastAPI + SQLAlchemy + PostgreSQL |
| ASR | 阿里云 DashScope Paraformer 实时语音识别 |
| RAG | 阿里云百炼 RAG 智能体应用 |
| TTS | 阿里云 CosyVoice 声音复刻 |
| 存储 | 阿里云 OSS |
| 部署 | 阿里云 ECS (Ubuntu 22.04) |

---

## 踩坑记录

### 1. DashScope ASR (Paraformer) — callback 参数问题

**问题**：dashscope >= 1.25 版本的 `Recognition` 类构造函数签名变更，`callback` 成为必填参数。

```
Recognition.__init__() missing 1 required positional argument: 'callback'
```

**原因**：旧版 dashscope 的 `Recognition` 不需要 callback，可以直接调用：
```python
# 旧版写法（dashscope < 1.25）—— 已不可用
recognition = Recognition(model="paraformer-realtime-v2", format="wav", sample_rate=16000)
result = recognition.call(audio_path)
text = result.output["sentence"]["text"]  # 这里也有问题，见下文
```

**解决**：提供一个空回调类，`call()` 是同步方法，回调实际不会被触发：
```python
from dashscope.audio.asr import Recognition, RecognitionCallback

class _NoopCallback(RecognitionCallback):
    pass

recognition = Recognition(
    model="paraformer-realtime-v2",
    callback=_NoopCallback(),
    format="wav",
    sample_rate=16000,
)
result = recognition.call(audio_path)
```

### 2. ASR 返回结果结构 — sentence 是列表不是字典

**问题**：ASR 识别成功但取不到文字，报 "ASR 未识别到任何文字"。

**原因**：`result.output["sentence"]` 是一个**列表**，不是字典。每个元素是一句话。

```python
# 错误写法
text = result.output["sentence"]["text"]

# 正确写法
sentences = result.get_sentence()  # 返回 list[dict]
text = "".join(s.get("text", "") for s in sentences)
```

**返回结构示例**：
```json
{
  "output": {
    "sentence": [
      {
        "sentence_id": 1,
        "text": "Hello word, 这里是阿里巴巴语音实验室。",
        "begin_time": 280,
        "end_time": 3820,
        "sentence_end": true
      }
    ]
  }
}
```

### 3. ASR 模型选择 — Paraformer vs Fun-ASR

| 对比项 | Paraformer 实时识别 | Fun-ASR 录音文件识别 |
|---|---|---|
| 单价 | **0.00024 元/秒** | 0.00033 元/秒 |
| 调用方式 | SDK 同步调用，支持本地文件 | 必须先上传到公网 URL（如 OSS） |
| 延迟 | 实时返回 | 异步任务，需轮询等待 |
| 适用场景 | 语音聊天、会议、直播 | 离线批量转写 |

**结论**：语音聊天场景选 Paraformer，更便宜、更快、更简单。

### 4. Flutter iOS 真机部署

#### 4.1 record 插件兼容性

**问题**：`record: ^5.1.0` 的 `record_linux` 子包与 Dart 3.8 不兼容。

**解决**：升级到 `record: ^6.2.0`。

#### 4.2 Xcode 代码签名

**问题**：`Signing for "Runner" requires a development team`。

**解决**：在 `ios/Runner.xcodeproj/project.pbxproj` 所有 Runner buildSettings 中添加：
```
DEVELOPMENT_TEAM = WQ3SY84DN5;
```

#### 4.3 iOS 权限配置

`ios/Runner/Info.plist` 中需要添加：

```xml
<!-- 麦克风 -->
<key>NSMicrophoneUsageDescription</key>
<string>需要使用麦克风进行语音录制</string>

<!-- 允许 HTTP 明文请求 -->
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoads</key>
    <true/>
    <key>NSAllowsLocalNetworking</key>
    <true/>
</dict>
```

> **重要**：不要添加 `NSLocalNetworkUsageDescription` 和 `NSBonjourServices`！这两项会触发 iOS 的本地网络权限检查，在 WiFi 下如果用户未授权，所有网络请求（包括公网）都会被静默拦截。只有连接局域网设备（如 IoT、AirPlay）才需要这些配置。连公网服务器不需要。

#### 4.4 iOS 国行设备首次安装 WiFi 无法联网（重要）

**现象**：APP 首次安装后，WiFi 下无法登录/注册，蜂窝数据下才会弹出 "允许XXX使用无线数据" 的系统授权弹窗。

**根本原因**：这是 **iOS 国行设备特有的系统行为**，从 iOS 10 开始存在，至今未修复。

- iOS 国行设备有一个特殊的"蜂窝网络权限"机制（中国特供功能）
- APP 首次安装后，第一次网络请求会触发系统弹窗 "是否允许XXX使用数据"
- **蜂窝数据下**：弹窗正常弹出，用户选择 "WLAN & Cellular" 后 WiFi + 蜂窝都能用
- **纯 WiFi 下**：系统**不弹窗**，网络请求被静默拦截，APP 完全无法联网
- 这不是 APP 代码问题，是 iOS 系统 bug，Flutter 官方有 [open issue #160326](https://github.com/flutter/flutter/issues/160326)

**用户侧解决方法**（告知用户）：
1. 首次打开 APP 前先开启蜂窝数据，授权后再切回 WiFi（推荐，一次性操作）
2. 去 **设置 → 蜂窝网络 → 使用无线局域网与蜂窝网络的App** → 找到本 APP → 改为 "WLAN与蜂窝网络"
3. 在蜂窝网络设置中随意切换任一 APP 的网络权限，可能触发系统刷新

**开发侧处理**：
- 检测到网络失败时，显示友好提示："网络连接失败，请前往 设置→蜂窝网络 允许本APP使用网络"
- 将 `ClientException`、`SocketException`、`No route to host` 等原始错误转为中文提示
- 微信、支付宝等大厂 APP 也采用同样的提示引导方案，无法从代码层面彻底解决

**参考资料**：
- [少数派：iOS 10 中国特供联网权限功能](https://sspai.com/post/35720)
- [iOS 应用第一次安装未获得网络权限处理](https://blog.csdn.net/liuxinzhongliubin/article/details/137079452)

#### 4.5 iOS 网络连接 "No route to host"

**现象**：手机 Safari 能访问后端 API，但 Flutter APP 报 `No route to host, errno = 65`。

**排查**：
- Mac 上安装了 ClashX Pro，设置了系统代理 `127.0.0.1:7890`
- iPhone 上安装了 Shadowrocket 等 VPN 应用（即使未连接也可能影响网络）
- WiFi 网络下始终无法连接

**解决方案**：
1. 将后端部署到阿里云 ECS 公网服务器
2. iPhone 使用 5G 蜂窝网络（绕过 WiFi 代理/VPN 干扰）

> 注意：iPhone 上的 VPN 类应用即使未激活连接，也可能修改网络路由规则，影响 APP 网络请求。

---

## 服务器部署

### 环境信息

- 服务器：阿里云 ECS `39.96.114.213` (Ubuntu 22.04)
- 后端路径：`/opt/voice_chat/`
- Python：3.10（系统自带）
- PostgreSQL：14
- 数据库：`voice_chat`，用户 `voicechat`

### 部署步骤

```bash
# 1. 安装依赖
apt update && apt install -y python3-pip postgresql postgresql-contrib

# 2. 创建数据库
sudo -u postgres psql -c "CREATE USER voicechat WITH PASSWORD 'voicechat123';"
sudo -u postgres psql -c "CREATE DATABASE voice_chat OWNER voicechat;"

# 3. 上传代码
scp -r backend/* root@39.96.114.213:/opt/voice_chat/

# 4. 安装 Python 依赖
cd /opt/voice_chat && pip3 install -r requirements.txt

# 5. 配置 .env
# DATABASE_URL=postgresql://voicechat:voicechat123@localhost:5432/voice_chat
# 其他 API Key 等

# 6. 启动服务
nohup python3 -m uvicorn app.main:app --host 0.0.0.0 --port 8000 > server.log 2>&1 &

# 7. 阿里云安全组放行 8000 端口
```

### 常用运维命令

```bash
# 查看日志
tail -f /opt/voice_chat/server.log

# 重启服务
kill $(pgrep -f 'uvicorn app.main') 2>/dev/null
cd /opt/voice_chat && nohup python3 -m uvicorn app.main:app --host 0.0.0.0 --port 8000 > server.log 2>&1 &

# 更新代码后重启
scp backend/app/services/asr_service.py root@39.96.114.213:/opt/voice_chat/app/services/
# 然后执行上面的重启命令

# 验证服务
curl http://39.96.114.213:8000/health
```

---

## 项目结构

```
liuwei_model/
├── backend/
│   ├── app/
│   │   ├── main.py              # FastAPI 入口 + lifespan
│   │   ├── config.py            # Settings (from .env)
│   │   ├── models.py            # SQLAlchemy: users, chat_messages
│   │   ├── database.py          # DB engine + session
│   │   ├── auth.py              # JWT + bcrypt + get_current_user
│   │   ├── api/
│   │   │   ├── auth.py          # POST /api/auth/register, /login
│   │   │   └── chat.py          # POST /api/chat/voice, GET /history
│   │   └── services/
│   │       ├── asr_service.py   # Paraformer 语音转文字
│   │       ├── rag_service.py   # 百炼 RAG 知识库问答
│   │       ├── tts_service.py   # CosyVoice TTS 语音合成
│   │       └── oss_service.py   # 阿里云 OSS 文件上传
│   ├── .env                     # 环境变量（不提交）
│   └── requirements.txt
│
└── flutter_voice_chat/
    ├── lib/
    │   ├── main.dart
    │   ├── config.dart           # API 地址配置
    │   ├── theme/app_theme.dart  # Ocean Depths 主题
    │   ├── models/message.dart
    │   ├── services/
    │   │   ├── api_service.dart  # HTTP API 封装
    │   │   └── auth_service.dart # Token 本地存储
    │   ├── providers/
    │   │   ├── auth_provider.dart
    │   │   └── chat_provider.dart
    │   └── ui/
    │       ├── screens/
    │       │   ├── login_screen.dart
    │       │   └── chat_screen.dart
    │       └── widgets/
    │           ├── voice_record_button.dart
    │           ├── message_bubble.dart
    │           └── audio_player_bar.dart
    ├── pubspec.yaml
    └── ios/Runner/Info.plist
```

---

## API 接口一览

| 方法 | 路径 | 说明 | 认证 |
|---|---|---|---|
| GET | `/health` | 健康检查 | 无 |
| POST | `/api/auth/register` | 注册 (phone, password, nickname) | 无 |
| POST | `/api/auth/login` | 登录 (phone, password) → token | 无 |
| POST | `/api/chat/voice` | 语音聊天 (multipart audio file) | JWT |
| POST | `/api/chat/text` | 文字聊天 ({"text": "..."}) | JWT |
| GET | `/api/chat/history` | 聊天历史 (?page=1&size=20) | JWT |

---

## 主题配色 — 微信风格

| 名称 | 色值 | 用途 |
|---|---|---|
| chatBg / headerBg | `#EDEDED` | 聊天背景、AppBar 背景 |
| userBubble | `#95EC69` | 用户消息气泡（微信绿） |
| aiBubble | `#FFFFFF` | AI 消息气泡（白色） |
| inputBarBg | `#F7F7F7` | 底部输入栏背景 |
| teal | `#2d8b8b` | 品牌色、登录按钮、用户头像 |
| deepNavy | `#1a2332` | AI 头像背景色 |
