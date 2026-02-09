# DashScope Chat API 文档

## 概述

DashScope 是阿里云百炼平台提供的大模型 API 服务。

### 支持区域
- 北京地域
- 新加坡地域
- 金融云

### HTTP 请求地址

**北京地域 / 金融云**

- **通义千问大语言模型**: `POST https://dashscope.aliyuncs.com/api/v1/services/aigc/text-generation/generation`
- **通义千问VL/Audio模型**: `POST https://dashscope.aliyuncs.com/api/v1/services/aigc/multimodal-generation/generation`

> SDK 调用无需配置 base_url。

**新加坡地域**

- **HTTP 请求地址**: `POST https://dashscope-intl.aliyuncs.com/compatible-mode/v1/chat/completions`
- **SDK 调用 base_url**: `https://dashscope-intl.aliyuncs.com/compatible-mode/v1`

## 前置条件

- 已获取并配置 API Key 到环境变量
- 如果通过 DashScope SDK 调用，需要安装 DashScope SDK
pip install -U dashscope

---

## 请求参数

### 基础示例 (Python)

```python
import os
import dashscope

messages = [
    {'role': 'system', 'content': 'You are a helpful assistant.'},
    {'role': 'user', 'content': '你是谁？'}
]
response = dashscope.Generation.call(
    # 若没有配置环境变量，请用百炼API Key将下行替换为：api_key="sk-xxx"
    api_key=os.getenv('DASHSCOPE_API_KEY'),
    model="qwen-plus",  # 可按需更换模型名称
    messages=messages,
    result_format='message'
)
print(response)
```

### 流式输出示例 (Python)

```python
import os
import dashscope

messages = [
    {'role': 'system', 'content': 'you are a helpful assistant'},
    {'role': 'user', 'content': '你是谁？'}
]
responses = dashscope.Generation.call(
    # 若没有配置环境变量，请用百炼API Key将下行替换为：api_key="sk-xxx"
    api_key=os.getenv('DASHSCOPE_API_KEY'),
    model="qwen-plus",  # 可按需更换模型名称
    messages=messages,
    result_format='message',
    stream=True,
    incremental_output=True
)
for response in responses:
    print(response)
```

### 联网搜索示例 (Python)

```python
import os
import dashscope

messages = [
    {'role': 'system', 'content': 'You are a helpful assistant.'},
    {'role': 'user', 'content': '杭州明天天气是什么？'}
]
response = dashscope.Generation.call(
    # 若没有配置环境变量，请用百炼API Key将下行替换为：api_key="sk-xxx"
    api_key=os.getenv('DASHSCOPE_API_KEY'),
    model="qwen-plus",  # 可按需更换模型名称
    messages=messages,
    enable_search=True,
    result_format='message'
)
print(response)
```

---

## 请求参数详解

### model (必选)
- **类型**: string
- **说明**: 模型名称
- **支持的模型**: Qwen 大语言模型（商业版、开源版）、Qwen-VL、Qwen-Coder、通义千问Audio、数学模型

### messages (必选)
- **类型**: array
- **说明**: 传递给大模型的上下文，按对话顺序排列
- **HTTP 调用**: 请将 messages 放入 input 对象中

### temperature (可选)
- **类型**: float
- **说明**: 采样温度，控制模型生成文本的多样性
- **取值范围**: [0, 2)
- **特性**: temperature 越高，生成的文本更多样；反之，生成的文本更确定
- **HTTP 调用**: 请将 temperature 放入 parameters 对象中
- **注意**: 不建议修改 QVQ 模型的默认 temperature 值

### top_p (可选)
- **类型**: float
- **说明**: 核采样的概率阈值，控制模型生成文本的多样性
- **取值范围**: (0, 1.0]
- **特性**: top_p 越高，生成的文本更多样；反之，生成的文本更确定
- **Java SDK**: topP
- **HTTP 调用**: 请将 top_p 放入 parameters 对象中
- **注意**: 不建议修改 QVQ 模型的默认 top_p 值

### top_k (可选)
- **类型**: integer
- **说明**: 生成过程中采样候选集的大小
- **特性**:
  - 取值越大，生成的随机性越高
  - 取值越小，生成的确定性越高
  - 取值为 None 或当 top_k 大于 100 时，表示不启用 top_k 策略，此时仅有 top_p 策略生效
- **取值范围**: 大于或等于 0
- **Java SDK**: topK
- **HTTP 调用**: 请将 top_k 放入 parameters 对象中
- **注意**: 不建议修改 QVQ 模型的默认 top_k 值

### enable_thinking (可选)
- **类型**: boolean
- **说明**: 使用混合思考模型时，是否开启思考模式，适用于 Qwen3、Qwen3-VL 模型
- **可选值**:
  - `true`: 开启（思考内容将通过 reasoning_content 字段返回）
  - `false`: 不开启
- **Java SDK**: enableThinking
- **HTTP 调用**: 请将 enable_thinking 放入 parameters 对象中

### thinking_budget (可选)
- **类型**: integer
- **说明**: 思考过程的最大长度，适用于 Qwen3-VL、Qwen3 的商业版与开源版模型
- **默认值**: 模型最大思维链长度
- **Java SDK**: thinkingBudget
- **HTTP 调用**: 请将 thinking_budget 放入 parameters 对象中

### enable_code_interpreter (可选)
- **类型**: boolean
- **默认值**: false
- **说明**: 是否开启代码解释器功能，仅适用于思考模式下的 qwen3-max-preview
- **可选值**: `true` / `false`
- **注意**: 不支持 Java SDK
- **HTTP 调用**: 请将 enable_code_interpreter 放入 parameters 对象中

### repetition_penalty (可选)
- **类型**: float
- **说明**: 模型生成时连续序列中的重复度
- **特性**: 提高 repetition_penalty 时可以降低模型生成的重复度，1.0 表示不做惩罚
- **取值范围**: 大于 0 即可
- **Java SDK**: repetitionPenalty
- **HTTP 调用**: 请将 repetition_penalty 放入 parameters 对象中
- **注意**:
  - 使用 qwen-vl-plus_2025-01-25 模型进行文字提取时，建议设置为 1.0
  - 不建议修改 QVQ 模型的默认值

### presence_penalty (可选)
- **类型**: float
- **说明**: 控制模型生成文本时的内容重复度
- **取值范围**: [-2.0, 2.0]
- **特性**: 正值降低重复度，负值增加重复度
- **使用建议**:
  - 创意写作或头脑风暴等场景：建议调高该值
  - 技术文档或正式文本等场景：建议调低该值
- **注意**:
  - 使用 qwen-vl-plus-2025-01-25 模型进行文字提取时，建议设置为 1.5
  - 不建议修改 QVQ 模型的默认值
  - Java SDK 不支持设置该参数
- **HTTP 调用**: 请将 presence_penalty 放入 parameters 对象中

### vl_high_resolution_images (可选)
- **类型**: boolean
- **默认值**: false
- **说明**: 是否将输入图像的像素上限提升至 16384 Token 对应的像素值
- **特性**:
  - `true`: 使用固定分辨率策略，忽略 max_pixels 设置
  - `false`: 实际分辨率由 max_pixels 与默认上限共同决定
- **Java SDK**: vlHighResolutionImages（需要的最低版本为 2.20.8）
- **HTTP 调用**: 请将 vl_high_resolution_images 放入 parameters 对象中

### vl_enable_image_hw_output (可选)
- **类型**: boolean
- **默认值**: false
- **说明**: 是否返回图像缩放后的尺寸
- **支持模型**: Qwen-VL 模型
- **Java SDK**: vlEnableImageHwOutput（最低版本为 2.20.8）
- **HTTP 调用**: 请将 vl_enable_image_hw_output 放入 parameters 对象中

### max_input_tokens (可选)
- **类型**: integer
- **说明**: 允许输入的最大 Token 长度
- **支持模型**: 目前仅支持 qwen-plus-0728/latest 模型
- **默认值**:
  - qwen-plus-latest: 129,024（后续可能调整至 1,000,000）
  - qwen-plus-2025-07-28: 1,000,000
- **注意**: Java SDK 暂不支持该参数
- **HTTP 调用**: 请将 max_input_tokens 放入 parameters 对象中

### max_tokens (可选)
- **类型**: integer
- **说明**: 用于限制模型输出的最大 Token 数
- **默认值与最大值**: 模型的最大输出长度
- **特性**: 若生成内容超过此值，生成将提前停止，且返回的 finish_reason 为 length
- **适用场景**: 生成摘要、关键词，或用于降低成本、缩短响应时间
- **注意**: max_tokens 不限制思考模型思维链的长度
- **Java SDK**: maxTokens（模型为通义千问VL/Audio时，为 maxLength，在 2.18.4 版本之后支持设置为 maxTokens）
- **HTTP 调用**: 请将 max_tokens 放入 parameters 对象中

### seed (可选)
- **类型**: integer
- **说明**: 随机数种子，用于确保在相同输入和参数下生成结果可复现
- **取值范围**: [0, 2³¹−1]
- **HTTP 调用**: 请将 seed 放入 parameters 对象中

### stream (可选)
- **类型**: boolean
- **默认值**: false
- **说明**: 是否流式输出回复
- **参数值**:
  - `false`: 模型生成完所有内容后一次性返回结果
  - `true`: 边生成边输出，即每生成一部分内容就立即输出一个片段（chunk）
- **注意**:
  - 该参数仅支持 Python SDK
  - 通过 Java SDK 实现流式输出请通过 streamCall 接口调用
  - 通过 HTTP 实现流式输出请在 Header 中指定 X-DashScope-SSE 为 enable
  - Qwen3 商业版（思考模式）、Qwen3 开源版、QwQ、QVQ 只支持流式输出

### incremental_output (可选)
- **类型**: boolean
- **默认值**: false（Qwen3-Max、Qwen3-VL、Qwen3 开源版、QwQ、QVQ 模型默认值为 true）
- **说明**: 在流式输出模式下是否开启增量输出（推荐设置为 true）
- **参数值**:
  - `false`: 每次输出为当前已经生成的整个序列
  - `true`（推荐）: 增量输出，后续输出内容不包含已输出的内容
- **Java SDK**: incrementalOutput
- **HTTP 调用**: 请将 incremental_output 放入 parameters 对象中
- **注意**:
  - QwQ 模型与思考模式下的 Qwen3 模型只支持设置为 true
  - Qwen3 开源版模型不支持设置为 false

### response_format (可选)
- **类型**: object
- **默认值**: `{"type": "text"}`
- **说明**: 返回内容的格式
- **可选值**:
  - `{"type": "text"}`: 输出文字回复
  - `{"type": "json_object"}`: 输出标准格式的 JSON 字符串
  - `{"type": "json_schema", "json_schema": {...}}`: 输出指定格式的 JSON 字符串
- **注意**: 若指定为 `{"type": "json_object"}`，需在提示词中明确指示模型输出 JSON
- **Java SDK**: responseFormat
- **HTTP 调用**: 请将 response_format 放入 parameters 对象中

### result_format (可选)
- **类型**: string
- **默认值**: text（Qwen3-Max、Qwen3-VL、QwQ 模型、Qwen3 开源模型与 Qwen-Long 模型默认值为 message）
- **说明**: 返回数据的格式（推荐设置为 message，可以更方便地进行多轮对话）
- **Java SDK**: resultFormat
- **HTTP 调用**: 请将 result_format 放入 parameters 对象中
- **注意**:
  - 模型为通义千问VL/QVQ/Audio时，设置 text 不生效
  - Qwen3-Max、Qwen3-VL、思考模式下的 Qwen3 模型只能设置为 message

### logprobs (可选)
- **类型**: boolean
- **默认值**: false
- **说明**: 是否返回输出 Token 的对数概率
- **支持模型**:
  - qwen-plus 系列的快照模型（不包含主线模型）
  - qwen-turbo 系列的快照模型（不包含主线模型）
  - Qwen3 开源模型
- **HTTP 调用**: 请将 logprobs 放入 parameters 对象中

### top_logprobs (可选)
- **类型**: integer
- **默认值**: 0
- **说明**: 指定在每一步生成时，返回模型最大概率的候选 Token 个数
- **取值范围**: [0, 5]
- **注意**: 仅当 logprobs 为 true 时生效
- **Java SDK**: topLogprobs
- **HTTP 调用**: 请将 top_logprobs 放入 parameters 对象中

### n (可选)
- **类型**: integer
- **默认值**: 1
- **说明**: 生成响应的个数
- **取值范围**: 1-4
- **适用场景**: 创意写作、广告文案等需要生成多个响应的场景
- **支持模型**: qwen-plus、Qwen3（非思考模式）、qwen-plus-character 模型
- **注意**:
  - 传入 tools 参数时固定为 1
  - 设置较大的 n 值不会增加输入 Token 消耗，会增加输出 Token 的消耗
- **HTTP 调用**: 请将 n 放入 parameters 对象中

### stop (可选)
- **类型**: string 或 array
- **说明**: 用于指定停止词，当模型生成的文本中出现 stop 指定的字符串或 token_id 时，生成将立即终止
- **用途**: 可传入敏感词以控制模型的输出
- **注意**: stop 为数组时，不可将 token_id 和字符串同时作为元素输入
- **HTTP 调用**: 请将 stop 放入 parameters 对象中

### tools (可选)
- **类型**: array
- **说明**: 包含一个或多个工具对象的数组，供模型在 Function Calling 中调用
- **注意**:
  - 使用 tools 时，必须将 result_format 设为 message
  - 发起 Function Calling 或提交工具执行结果时，都必须设置 tools 参数
  - 暂时不支持 qwen-vl 与 qwen-audio 系列模型
- **HTTP 调用**: 请将 tools 放入 parameters 对象中

### tool_choice (可选)
- **类型**: string 或 object
- **默认值**: auto
- **说明**: 工具选择策略
- **可选值**:
  - `auto`: 大模型自主选择工具策略
  - `none`: 临时禁用工具调用
  - `{"type": "function", "function": {"name": "the_function_to_call"}}`: 强制调用某个工具
- **注意**: 思考模式的模型不支持强制调用某个工具
- **Java SDK**: toolChoice
- **HTTP 调用**: 请将 tool_choice 放入 parameters 对象中

### parallel_tool_calls (可选)
- **类型**: boolean
- **默认值**: false
- **说明**: 是否开启并行工具调用
- **可选值**: `true` / `false`
- **Java SDK**: parallelToolCalls
- **HTTP 调用**: 请将 parallel_tool_calls 放入 parameters 对象中

### enable_search (可选)
- **类型**: boolean
- **默认值**: false
- **说明**: 模型在生成文本时是否使用互联网搜索结果进行参考
- **取值**:
  - `true`: 启用互联网搜索，模型会将搜索结果作为文本生成过程中的参考信息
  - `false`: 关闭互联网搜索
- **注意**: 启用互联网搜索功能可能会增加 Token 的消耗
- **Java SDK**: enableSearch
- **HTTP 调用**: 请将 enable_search 放入 parameters 对象中

### search_options (可选)
- **类型**: object
- **说明**: 联网搜索的策略，仅当 enable_search 为 true 时生效
- **Java SDK**: searchOptions
- **HTTP 调用**: 请将 search_options 放入 parameters 对象中

### X-DashScope-DataInspection (可选)
- **类型**: string (HTTP Header)
- **说明**: 在通义千问 API 的内容安全能力基础上，是否进一步识别输入输出内容的违规信息
- **取值**:
  - `'{"input":"cip","output":"cip"}'`: 进一步识别
  - 不设置该参数: 不进一步识别
- **HTTP 调用**: 请放入请求头 `-H "X-DashScope-DataInspection: {\"input\": \"cip\", \"output\": \"cip\"}"`
- **Python SDK**: 通过 headers 配置 `headers={'X-DashScope-DataInspection': '{"input":"cip","output":"cip"}'}`
- **注意**:
  - 不支持通过 Java SDK 设置
  - 不适用于 Qwen-Audio 系列模型

---

## 响应对象

流式与非流式输出格式一致：

```json
{
  "status_code": 200,
  "request_id": "902fee3b-f7f0-9a8c-96a1-6b4ea25af114",
  "code": "",
  "message": "",
  "output": {
    "text": null,
    "finish_reason": null,
    "choices": [
      {
        "finish_reason": "stop",
        "message": {
          "role": "assistant",
          "content": "我是阿里云开发的一款超大规模语言模型，我叫通义千问。"
        }
      }
    ]
  },
  "usage": {
    "input_tokens": 22,
    "output_tokens": 17,
    "total_tokens": 39
  }
}
```

### 响应字段说明

| 字段 | 类型 | 说明 |
|------|------|------|
| status_code | string | 本次请求的状态码。200 表示请求成功，否则表示请求失败。Java SDK 不会返回该参数，调用失败会抛出异常 |
| request_id | string | 本次调用的唯一标识符。Java SDK 返回参数为 requestId |
| code | string | 错误码，调用成功时为空值。只有 Python SDK 返回该参数 |
| output | object | 调用结果信息 |
| output.choices | array | 返回的选项列表 |
| output.choices[].finish_reason | string | 生成结束的原因（stop: 正常结束, length: 达到 max_tokens 限制） |
| output.choices[].message | object | 模型返回的消息 |
| output.choices[].message.role | string | 消息角色（assistant） |
| output.choices[].message.content | string | 消息内容 |
| usage | object | 本次请求使用的 Token 信息 |
| usage.input_tokens | integer | 输入 Token 数 |
| usage.output_tokens | integer | 输出 Token 数 |
| usage.total_tokens | integer | 总 Token 数 |

---

## 错误处理

如果模型调用失败并返回报错信息，请参见官方错误信息文档进行解决。
