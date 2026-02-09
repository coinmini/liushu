# 阿里云百炼应用 API 文档

## 概述

通过 DashScope SDK 或 HTTP 请求方式，将阿里云百炼的智能体应用集成至业务系统。

## 前提条件

### 1. 获取凭证

- **API Key**: 前往[密钥管理页面](https://bailian.console.aliyun.com/)创建并获取
- **应用ID (APP_ID)**: 前往[应用管理页面](https://bailian.console.aliyun.com/)创建智能体应用，在应用卡片上复制

### 2. 安装 SDK

```bash
python3 -m pip install -U dashscope
```

### 3. 配置环境变量

```bash
export DASHSCOPE_API_KEY="sk-xxx"
```

---

## API 参考

### Application.call()

调用百炼智能体应用的主要方法。

#### 基础参数

| 参数名 | 类型 | 必填 | 描述 |
|--------|------|------|------|
| `api_key` | str | 是 | API密钥，建议从环境变量读取 |
| `app_id` | str | 是 | 应用ID |
| `prompt` | str | 是 | 用户输入的提示词 |

#### 多轮对话参数

| 参数名 | 类型 | 必填 | 描述 |
|--------|------|------|------|
| `session_id` | str | 否 | 会话ID，用于多轮对话。系统自动从云端加载存储的对话历史 |
| `messages` | list | 否 | 对话消息列表。若同时传入 session_id 和 messages，优先使用 messages |

#### 流式输出参数

| 参数名 | 类型 | 必填 | 默认值 | 描述 |
|--------|------|------|--------|------|
| `stream` | bool | 否 | False | 是否启用流式输出 |
| `incremental_output` | bool | 否 | False | 是否增量输出（仅在 stream=True 时有效） |

#### 知识库检索参数 (rag_options)

| 参数名 | 类型 | 必填 | 描述 |
|--------|------|------|------|
| `pipeline_ids` | list[str] | 否 | 知识库ID列表 |
| `file_ids` | list[str] | 否 | 非结构化文档ID列表 |
| `tags` | list[str] | 否 | 文档标签列表 |
| `metadata_filter` | dict | 否 | 文档元数据键值对过滤条件 |

#### 深度思考参数

| 参数名 | 类型 | 必填 | 默认值 | 描述 |
|--------|------|------|--------|------|
| `has_thoughts` | bool | 否 | False | 是否返回思考过程 |
| `enable_thinking` | bool | 否 | - | 是否开启思考模式（仅对Qwen3模型有效） |

---

## 响应结构

### Response 对象

| 字段 | 类型 | 描述 |
|------|------|------|
| `status_code` | int | HTTP状态码，200表示成功 |
| `request_id` | str | 请求ID |
| `message` | str | 错误信息（仅在失败时返回） |
| `output` | Output | 输出内容 |
| `usage` | Usage | 使用量统计 |

### Output 对象

| 字段 | 类型 | 描述 |
|------|------|------|
| `text` | str | 模型回复的文本内容 |
| `finish_reason` | str | 结束原因，如 "stop" |
| `session_id` | str | 会话ID，用于多轮对话 |
| `thoughts` | list | 思考过程（需设置 has_thoughts=True） |
| `doc_references` | list | 文档引用来源 |

### Thoughts 对象

| 字段 | 类型 | 描述 |
|------|------|------|
| `action_type` | str | 动作类型："reasoning"(思考过程) 或 "agentRag"(检索过程) |
| `thought` | str | 思考内容 |
| `observation` | str | 检索结果 |

---

## 使用示例

### 1. 基础调用

```python
import os
from http import HTTPStatus
from dashscope import Application

response = Application.call(
    api_key=os.getenv("DASHSCOPE_API_KEY"),
    app_id='YOUR_APP_ID',
    prompt='你是谁？'
)

if response.status_code != HTTPStatus.OK:
    print(f'request_id={response.request_id}')
    print(f'code={response.status_code}')
    print(f'message={response.message}')
else:
    print(response.output.text)
```

### 2. 多轮对话

```python
import os
from http import HTTPStatus
from dashscope import Application

# 第一轮对话
response = Application.call(
    api_key=os.getenv("DASHSCOPE_API_KEY"),
    app_id='YOUR_APP_ID',
    prompt='你是谁？'
)

if response.status_code == HTTPStatus.OK:
    # 第二轮对话，使用 session_id 保持上下文
    response_next = Application.call(
        api_key=os.getenv("DASHSCOPE_API_KEY"),
        app_id='YOUR_APP_ID',
        prompt='你有什么技能?',
        session_id=response.output.session_id
    )

    if response_next.status_code == HTTPStatus.OK:
        print(response_next.output.text)
```

### 3. 流式输出

```python
import os
from http import HTTPStatus
from dashscope import Application

responses = Application.call(
    api_key=os.getenv("DASHSCOPE_API_KEY"),
    app_id='YOUR_APP_ID',
    prompt='你是谁？',
    stream=True,
    incremental_output=True
)

for response in responses:
    if response.status_code == HTTPStatus.OK:
        print(response.output.text, end='')
```

### 4. 检索知识库

```python
import os
from http import HTTPStatus
from dashscope import Application

response = Application.call(
    api_key=os.getenv("DASHSCOPE_API_KEY"),
    app_id='YOUR_APP_ID',
    prompt='请帮我推荐一款3000元以下的手机',
    rag_options={
        "pipeline_ids": ["YOUR_PIPELINE_ID1", "YOUR_PIPELINE_ID2"],
    }
)

if response.status_code == HTTPStatus.OK:
    print(response.output.text)
```

### 5. 检索指定文档

```python
import os
from http import HTTPStatus
from dashscope import Application

response = Application.call(
    api_key=os.getenv("DASHSCOPE_API_KEY"),
    app_id='YOUR_APP_ID',
    prompt='请帮我推荐一款3000元以下的手机',
    rag_options={
        "pipeline_ids": ["YOUR_PIPELINE_ID"],
        "file_ids": ["YOUR_FILE_ID1", "YOUR_FILE_ID2"],
        "metadata_filter": {
            "key1": "value1",
            "key2": "value2"
        },
        "tags": ["tag1", "tag2"]
    }
)

if response.status_code == HTTPStatus.OK:
    print(response.output.text)
```

### 6. 深度思考模式（流式）

```python
import os
from http import HTTPStatus
from dashscope import Application

response = Application.call(
    api_key=os.getenv('DASHSCOPE_API_KEY'),
    app_id='YOUR_APP_ID',
    prompt='你是谁？',
    stream=True,
    incremental_output=True,
    has_thoughts=True
)

reasoning_content = []
answer_content = ""

for chunk in response:
    if chunk.status_code != HTTPStatus.OK:
        print(f'Error: {chunk.message}')
        continue

    # 处理思考过程
    if chunk.output.thoughts:
        for thought in chunk.output.thoughts:
            if thought.action_type == 'reasoning':
                print(thought.thought, end="", flush=True)
                reasoning_content.append(thought.thought)

    # 处理回答内容
    if chunk.output.text:
        print(chunk.output.text, end="", flush=True)
        answer_content += chunk.output.text
```

---

## 错误处理

当 `response.status_code != HTTPStatus.OK` 时，表示请求失败。

```python
if response.status_code != HTTPStatus.OK:
    print(f'request_id={response.request_id}')
    print(f'code={response.status_code}')
    print(f'message={response.message}')
    # 参考文档：https://help.aliyun.com/zh/model-studio/developer-reference/error-code
```

---

## 注意事项

1. **API Key 安全**: 不建议在生产环境中直接将 API Key 硬编码到代码中，建议使用环境变量
2. **知识库优先级**: 若同时在应用内关联知识库和 API 调用时传入知识库ID，只会检索 API 调用时传入的知识库
3. **文档检索**: 传入文档ID时，需要同时传入文档所属的知识库ID，检索才会生效
4. **深度思考**: 使用深度思考模型时，建议使用流式输出方式以降低超时风险
5. **SDK版本**: 使用知识库功能时，建议 dashscope SDK 版本 >= 1.20.11
