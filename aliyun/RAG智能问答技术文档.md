# RAG 智能问答技术文档

---

## 一、文档概述

| 属性 | 说明 |
| :--- | :--- |
| **项目名称** | 全球工程与矿山机械资讯平台 - RAG 智能问答模块 |
| **文档类型** | 技术开发文档 |
| **版本** | v1.4 |
| **技术方案** | 阿里云百炼知识库 + 智能体应用（全托管 RAG 服务） |
| **相关文档** | [技术开发文档](技术开发文档.md)、[数据库设计文档](数据库设计文档.md) |

---

## 二、开发阶段划分

### 2.1 MVP 阶段（核心功能）

| 模块 | 功能 | 说明 |
| :--- | :--- | :--- |
| **知识库** | `subsidy_policies` 补贴政策库 | 核心业务场景 |
| **API** | `POST /api/v1/rag/subsidy/chat` | 补贴咨询问答接口 |
| **百炼客户端** | `BailianClient.retrieve()` | 基础检索能力 |
| **服务层** | `answer_subsidy_question()` | 问答核心逻辑 |
| **数据库** | `rag_conversations` + `rag_messages` | 对话记录存储 |
| **环境变量** | 阿里云凭证 + `BAILIAN_SUBSIDY_INDEX_ID` | 最小配置 |

### 2.2 后续迭代功能

| 阶段 | 功能 | 优先级 |
| :--- | :--- | :--- |
| **Phase 2** | 展会信息库 `exhibition_info` | 高 |
| **Phase 2** | 展会推荐接口 `/rag/exhibition/recommend` | 高 |
| **Phase 2** | 对话历史接口 `GET/DELETE /conversations/{id}` | 中 |
| **Phase 3** | 申请案例库 `application_cases` | 中 |
| **Phase 3** | 常见问题库 `faq_knowledge` | 中 |
| **Phase 3** | 高级检索过滤 `search_filters` | 中 |
| **Phase 4** | 知识库同步记录表 `bailian_sync_logs` | 低 |
| **Phase 4** | Celery 定期更新任务 | 低 |
| **Phase 4** | 监控指标与日志记录 | 低 |
| **Phase 4** | 用户反馈系统 | 低 |

### 2.3 MVP 实现清单

```
backend/
├── app/ai/bailian.py           # 仅 retrieve() 方法
├── app/services/rag_service.py # 仅 answer_subsidy_question()
├── app/api/v1/rag.py           # 仅 POST /subsidy/chat
└── app/models/rag.py           # conversations + messages 表

环境变量（MVP 必需）:
- ALIBABA_CLOUD_ACCESS_KEY_ID
- ALIBABA_CLOUD_ACCESS_KEY_SECRET
- WORKSPACE_ID
- BAILIAN_SUBSIDY_INDEX_ID
```

---

## 三、方案选型

### 3.1 方案对比

| 维度 | 阿里云百炼 RAG | 自建方案 (pgvector) |
| :--- | :--- | :--- |
| **成本** | 完全免费（API调用+存储） | pgvector + OpenAI Embedding API 费用 |
| **部署复杂度** | API 调用即用 | 需配置 PostgreSQL 扩展、维护向量索引 |
| **文件处理** | 自动解析 PDF/DOCX/PPT 等 | 需自行实现文件解析和分块逻辑 |
| **向量化** | 内置，无需额外配置 | 需调用 OpenAI Embedding API |
| **灵活性** | 受限于平台功能 | 完全可控 |
| **数据安全** | 数据存储在阿里云 | 数据本地化 |

### 3.2 选型结论

采用 **阿里云百炼知识库** 作为 RAG 核心方案，原因：

1. **零成本**：知识库所有功能及 API 调用均免费
2. **开发效率高**：无需自行实现文档解析、分块、向量化逻辑
3. **运维简单**：无需维护 pgvector 扩展和向量索引
4. **文件支持全面**：原生支持 PDF、DOCX、PPT 等格式，适合补贴政策文档

---

## 四、整体架构

### 4.1 架构设计图

```
┌─────────────────────────────────────────────────────────────────┐
│                        用户提问                                  │
│            "苏州企业参加 Bauma 2025 能补贴多少？"                  │
└────────────────────────────┬────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────┐
│                   Step 1: 问题预处理                             │
│              意图识别 + 区域提取 + 关键词优化                      │
└────────────────────────────┬────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────┐
│                 Step 2: 阿里云百炼知识库检索                      │
│                    Retrieve API 调用                             │
├─────────────────────────────────────────────────────────────────┤
│ - 补贴政策知识库 (subsidy_policies)                              │
│ - 展会信息知识库 (exhibition_info)                               │
│ - 申请案例知识库 (application_cases)                             │
│ - 常见问题知识库 (faq_knowledge)                                 │
└────────────────────────────┬────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────┐
│                   Step 3: 检索结果处理                           │
│         解析 Nodes 节点 → 提取文本切片和元数据                     │
└────────────────────────────┬────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────┐
│                   Step 4: 结果整合与输出                         │
│           基于检索结果构建结构化回答 + 来源引用                    │
└────────────────────────────┬────────────────────────────────────┘
                             │
                             ▼
┌─────────────────────────────────────────────────────────────────┐
│                        回答输出                                  │
│  "根据苏州市中小企业国际市场开拓资金政策，您参加 Bauma 2025        │
│   预计可获得 50%-70% 的展位费补贴，最高不超过 30 万元..."          │
│                                                                 │
│  来源：苏州市商务局文件 (score: 0.92)                             │
└─────────────────────────────────────────────────────────────────┘
```

### 4.2 技术组件

| 组件 | 技术选型 | 说明 |
| :--- | :--- | :--- |
| **知识库服务** | 阿里云百炼 | 文档存储、向量化、检索（Retrieve API） |
| **文档解析** | 阿里云百炼 | 自动解析 PDF/DOCX/PPT 等格式 |
| **对话管理** | PostgreSQL | 存储对话历史 |
| **API 网关** | FastAPI | 统一接口服务 |

---

## 五、阿里云百炼配置

### 5.1 知识库规划

| 知识库名称 | 用途 | 文档类型 | 更新频率 |
| :--- | :--- | :--- | :--- |
| `subsidy_policies` | 补贴政策库 | PDF、DOCX | 每月更新 |
| `exhibition_info` | 展会信息库 | PDF、结构化数据 | 每周更新 |
| `application_cases` | 申请案例库 | DOCX、TXT | 按需更新 |
| `faq_knowledge` | 常见问题库 | TXT、Markdown | 按需更新 |

### 5.2 知识库创建流程

```
┌──────────────┐     ┌──────────────┐     ┌──────────────┐
│  上传文件     │ ──→ │  添加到类目   │ ──→ │  构建索引    │
│ ApplyFile    │     │  AddFile     │     │ SubmitIndex  │
│ UploadLease  │     │              │     │ Job          │
└──────────────┘     └──────────────┘     └──────────────┘
```

### 5.3 核心 API 接口

| 接口 | 功能 | 使用场景 |
| :--- | :--- | :--- |
| `CreateIndex` | 创建知识库 | 初始化新知识库 |
| `ApplyFileUploadLease` | 申请文件上传凭证 | 上传文档前调用 |
| `AddFile` | 添加文件到类目 | 文件上传后关联到知识库 |
| `SubmitIndexJob` | 提交索引构建任务 | 知识库初始化/全量更新 |
| `SubmitIndexAddDocumentsJob` | 增量添加文档 | 日常文档更新 |
| `Retrieve` | 知识检索 | 用户问答时调用 |
| `DeleteIndexDocument` | 删除文档 | 移除过期政策 |
| `Application.call` | 调用智能体应用 | 智能问答、多轮对话 |

### 5.4 智能体应用调用（推荐方案）

除了直接使用 Retrieve API 检索知识库外，还可以通过 **百炼智能体应用** 实现更智能的问答体验。智能体应用封装了知识库检索 + LLM 生成的完整流程。

#### 5.4.1 前置配置

1. **获取凭证**
   - API Key：前往[密钥管理页面](https://bailian.console.aliyun.com/)创建
   - 应用 ID (APP_ID)：前往[应用管理页面](https://bailian.console.aliyun.com/)创建智能体应用

2. **安装 SDK**
   ```bash
   pip install -U dashscope
   ```

3. **配置环境变量**
   ```bash
   export DASHSCOPE_API_KEY="sk-xxx"
   export BAILIAN_APP_ID="your-app-id"
   ```

#### 5.4.2 Application.call() 参数说明

| 参数名 | 类型 | 必填 | 说明 |
| :--- | :--- | :--- | :--- |
| `api_key` | str | 是 | API 密钥，建议从环境变量读取 |
| `app_id` | str | 是 | 应用 ID |
| `prompt` | str | 是 | 用户输入的提示词 |
| `session_id` | str | 否 | 会话 ID，用于多轮对话 |
| `stream` | bool | 否 | 是否启用流式输出（默认 False） |
| `incremental_output` | bool | 否 | 是否增量输出（仅 stream=True 时有效） |
| `has_thoughts` | bool | 否 | 是否返回思考过程（默认 False） |
| `rag_options` | dict | 否 | 知识库检索参数 |

#### 5.4.3 rag_options 知识库检索参数

| 参数名 | 类型 | 说明 |
| :--- | :--- | :--- |
| `pipeline_ids` | list[str] | 知识库 ID 列表 |
| `file_ids` | list[str] | 非结构化文档 ID 列表 |
| `tags` | list[str] | 文档标签列表 |
| `metadata_filter` | dict | 文档元数据键值对过滤条件 |

#### 5.4.4 响应结构

| 字段 | 类型 | 说明 |
| :--- | :--- | :--- |
| `status_code` | int | HTTP 状态码，200 表示成功 |
| `request_id` | str | 请求 ID |
| `output.text` | str | 模型回复的文本内容 |
| `output.session_id` | str | 会话 ID，用于多轮对话 |
| `output.thoughts` | list | 思考过程（需设置 has_thoughts=True） |
| `output.doc_references` | list | 文档引用来源 |

### 5.5 Retrieve 检索参数配置

```json
{
  "index_id": "subsidy_policies",
  "query": "苏州企业参加境外展会补贴政策",
  "rerank": true,
  "rerank_min_score": 0.3,
  "rerank_top_n": 10,
  "save_retriever_history": true,
  "search_filters": [
    {
      "key": "province",
      "value": "江苏省",
      "operator": "eq"
    }
  ]
}
```

| 参数 | 说明 | 推荐值 |
| :--- | :--- | :--- |
| `rerank` | 是否启用重排序 | `true` |
| `rerank_min_score` | 最低相关性分数 | `0.3` |
| `rerank_top_n` | 返回结果数量 | `10` |
| `save_retriever_history` | 保存检索历史 | `true` |

---

## 六、服务实现

### 6.1 项目结构

```
app/
├── ai/
│   ├── __init__.py
│   └── bailian.py          # 阿里云百炼客户端
├── services/
│   ├── rag_service.py       # RAG 核心服务
│   └── knowledge_service.py # 知识库管理服务
├── api/v1/
│   └── rag.py               # RAG API 路由
└── schemas/
    └── rag.py               # RAG 数据模型
```

### 6.2 百炼客户端封装

```python
# app/ai/bailian.py
import os
from typing import List, Dict, Optional, Generator
from http import HTTPStatus
from alibabacloud_bailian20231229.client import Client as bailian20231229Client
from alibabacloud_bailian20231229 import models as bailian_20231229_models
from alibabacloud_tea_openapi import models as open_api_models
from alibabacloud_tea_util import models as util_models
from alibabacloud_tea_util.client import Client as UtilClient
from dashscope import Application
from app.config import settings


class BailianClient:
    """阿里云百炼知识库客户端"""

    def __init__(self):
        """创建并配置阿里云百炼客户端"""
        config = open_api_models.Config(
            access_key_id=os.environ.get('ALIBABA_CLOUD_ACCESS_KEY_ID'),
            access_key_secret=os.environ.get('ALIBABA_CLOUD_ACCESS_KEY_SECRET')
        )
        config.endpoint = 'bailian.cn-beijing.aliyuncs.com'
        self.client = bailian20231229Client(config)
        self.workspace_id = os.environ.get('WORKSPACE_ID')
        self.api_key = os.environ.get('DASHSCOPE_API_KEY')
        self.app_id = os.environ.get('BAILIAN_APP_ID')

    def retrieve(
        self,
        index_id: str,
        query: str,
        filters: Optional[List[Dict]] = None
    ) -> Dict:
        """
        在指定的知识库中检索信息

        Args:
            index_id: 知识库ID
            query: 检索查询语句
            filters: 过滤条件（可选）

        Returns:
            检索结果，包含 nodes 列表
        """
        headers = {}
        retrieve_request = bailian_20231229_models.RetrieveRequest(
            index_id=index_id,
            query=query
        )
        runtime = util_models.RuntimeOptions()

        response = self.client.retrieve_with_options(
            self.workspace_id,
            retrieve_request,
            headers,
            runtime
        )

        # 解析返回结果
        results = []
        if response.body and response.body.data and response.body.data.nodes:
            for node in response.body.data.nodes:
                results.append({
                    "text": node.text,
                    "score": node.score,
                    "metadata": {
                        "doc_id": node.metadata.get("doc_id", ""),
                        "doc_name": node.metadata.get("doc_name", ""),
                        "title": node.metadata.get("title", ""),
                        "content": node.metadata.get("content", "")
                    }
                })

        return {
            "status": response.body.status,
            "request_id": response.body.request_id,
            "nodes": results
        }

    def call_application(
        self,
        prompt: str,
        session_id: Optional[str] = None,
        rag_options: Optional[Dict] = None,
        stream: bool = False,
        has_thoughts: bool = False
    ) -> Dict:
        """
        调用百炼智能体应用（非流式）

        Args:
            prompt: 用户输入的提示词
            session_id: 会话ID，用于多轮对话
            rag_options: 知识库检索参数
            stream: 是否流式输出
            has_thoughts: 是否返回思考过程

        Returns:
            应用响应结果
        """
        kwargs = {
            "api_key": self.api_key,
            "app_id": self.app_id,
            "prompt": prompt,
            "stream": stream,
            "has_thoughts": has_thoughts
        }

        if session_id:
            kwargs["session_id"] = session_id

        if rag_options:
            kwargs["rag_options"] = rag_options

        response = Application.call(**kwargs)

        if response.status_code != HTTPStatus.OK:
            return {
                "success": False,
                "request_id": response.request_id,
                "code": response.status_code,
                "message": response.message
            }

        return {
            "success": True,
            "request_id": response.request_id,
            "session_id": response.output.session_id,
            "text": response.output.text,
            "finish_reason": response.output.finish_reason,
            "thoughts": response.output.thoughts if has_thoughts else None,
            "doc_references": getattr(response.output, 'doc_references', None)
        }

    def call_application_stream(
        self,
        prompt: str,
        session_id: Optional[str] = None,
        rag_options: Optional[Dict] = None,
        has_thoughts: bool = False
    ) -> Generator[Dict, None, None]:
        """
        调用百炼智能体应用（流式输出）

        Args:
            prompt: 用户输入的提示词
            session_id: 会话ID，用于多轮对话
            rag_options: 知识库检索参数
            has_thoughts: 是否返回思考过程

        Yields:
            流式响应数据块
        """
        kwargs = {
            "api_key": self.api_key,
            "app_id": self.app_id,
            "prompt": prompt,
            "stream": True,
            "incremental_output": True,
            "has_thoughts": has_thoughts
        }

        if session_id:
            kwargs["session_id"] = session_id

        if rag_options:
            kwargs["rag_options"] = rag_options

        responses = Application.call(**kwargs)

        for chunk in responses:
            if chunk.status_code != HTTPStatus.OK:
                yield {
                    "type": "error",
                    "code": chunk.status_code,
                    "message": chunk.message
                }
                continue

            # 处理思考过程
            if has_thoughts and chunk.output.thoughts:
                for thought in chunk.output.thoughts:
                    if thought.action_type == 'reasoning':
                        yield {
                            "type": "thought",
                            "content": thought.thought
                        }
                    elif thought.action_type == 'agentRag':
                        yield {
                            "type": "retrieval",
                            "observation": thought.observation
                        }

            # 处理回答内容
            if chunk.output.text:
                yield {
                    "type": "text",
                    "content": chunk.output.text,
                    "session_id": chunk.output.session_id
                }
```

### 6.3 RAG 核心服务

```python
# app/services/rag_service.py
import os
from typing import Dict, List, Optional
from sqlalchemy.ext.asyncio import AsyncSession
from app.ai.bailian import BailianClient
from app.models.rag import RAGConversation, RAGMessage


class RAGService:
    """RAG 智能问答服务（基于阿里云百炼）"""

    # 知识库ID配置
    KNOWLEDGE_BASES = {
        "subsidy": os.environ.get('BAILIAN_SUBSIDY_INDEX_ID'),
        "exhibition": os.environ.get('BAILIAN_EXHIBITION_INDEX_ID'),
        "cases": os.environ.get('BAILIAN_CASES_INDEX_ID'),
        "faq": os.environ.get('BAILIAN_FAQ_INDEX_ID'),
    }

    def __init__(self, db: AsyncSession, bailian_client: BailianClient):
        self.db = db
        self.bailian = bailian_client

    def answer_subsidy_question(
        self,
        question: str,
        conversation_id: Optional[str] = None,
        user_region: Optional[str] = None
    ) -> Dict:
        """
        补贴咨询问答（基于百炼知识库检索）

        Args:
            question: 用户问题
            conversation_id: 对话ID（多轮对话）
            user_region: 用户所在地区

        Returns:
            回答结果，包含检索内容和来源
        """
        # 1. 知识库检索
        retrieve_result = self.bailian.retrieve(
            index_id=self.KNOWLEDGE_BASES["subsidy"],
            query=question
        )

        nodes = retrieve_result.get("nodes", [])

        # 2. 构建结构化回答
        answer = self._build_answer_from_nodes(nodes, question)

        # 3. 保存对话记录
        conv_id = self._save_conversation(
            conversation_id=conversation_id,
            question=question,
            answer=answer,
            sources=[n["metadata"].get("doc_name", "") for n in nodes]
        )

        # 4. 构建响应
        return {
            "conversation_id": conv_id,
            "request_id": retrieve_result.get("request_id"),
            "answer": answer,
            "sources": [
                {
                    "title": node["metadata"].get("title", ""),
                    "doc_name": node["metadata"].get("doc_name", ""),
                    "score": node["score"],
                    "snippet": node["text"][:200]
                }
                for node in nodes[:5]
            ],
            "suggested_actions": self._get_suggested_actions(question)
        }

    def recommend_exhibitions(
        self,
        user_profile: str,
        preferences: Optional[str] = None,
        limit: int = 5
    ) -> List[Dict]:
        """
        展会智能推荐

        Args:
            user_profile: 用户画像描述
            preferences: 用户偏好
            limit: 返回数量

        Returns:
            推荐展会列表
        """
        query = f"{user_profile} {preferences or ''}"

        retrieve_result = self.bailian.retrieve(
            index_id=self.KNOWLEDGE_BASES["exhibition"],
            query=query
        )

        nodes = retrieve_result.get("nodes", [])

        # 提取展会信息并排序
        exhibitions = []
        for node in nodes[:limit]:
            exhibitions.append({
                "id": node["metadata"].get("doc_id"),
                "name": node["metadata"].get("title"),
                "match_score": node["score"],
                "match_reason": node["text"][:100]
            })

        return exhibitions

    def _build_answer_from_nodes(self, nodes: List[Dict], question: str) -> str:
        """基于检索结果构建回答"""
        if not nodes:
            return "抱歉，未找到相关信息。建议您联系桦盛客服获取更详细的咨询。"

        # 整合检索到的文本切片
        answer_parts = []
        answer_parts.append("根据知识库检索结果：\n")

        for i, node in enumerate(nodes[:3], 1):
            title = node["metadata"].get("title", "")
            text = node["text"]
            score = node["score"]
            answer_parts.append(f"\n**来源 {i}** ({title}, 相关度: {score:.2f}):\n{text}\n")

        answer_parts.append("\n---\n*如需更详细的咨询，请联系桦盛客服。*")

        return "\n".join(answer_parts)

    def _extract_province(self, region: str) -> Optional[str]:
        """从地区字符串提取省份"""
        provinces = [
            "北京", "上海", "天津", "重庆",
            "江苏", "浙江", "广东", "山东", "河南", "四川",
            "湖北", "湖南", "福建", "安徽", "河北", "陕西",
        ]
        for p in provinces:
            if p in region:
                return f"{p}省" if p not in ["北京", "上海", "天津", "重庆"] else f"{p}市"
        return None

    def _get_suggested_actions(self, question: str) -> List[Dict]:
        """根据问答内容生成建议操作"""
        actions = []

        if "补贴" in question or "申请" in question:
            actions.append({
                "type": "download",
                "label": "下载申请材料包",
                "requires_login": True
            })

        if "展会" in question:
            actions.append({
                "type": "booking",
                "label": "预约展会咨询",
                "requires_login": True
            })

        actions.append({
            "type": "contact",
            "label": "联系桦盛客服",
            "requires_login": False
        })

        return actions

    def _get_conversation_history(
        self,
        conversation_id: str,
        limit: int = 10
    ) -> List[Dict]:
        """获取对话历史"""
        # 查询数据库获取历史消息
        return []

    def _save_conversation(
        self,
        conversation_id: Optional[str],
        question: str,
        answer: str,
        sources: List[str]
    ) -> str:
        """保存对话记录"""
        # 实现对话保存逻辑
        return conversation_id or "new_conv_id"
```

### 6.4 完整示例

```python
# main.py - 完整调用示例
import os
from alibabacloud_bailian20231229 import models as bailian_20231229_models
from alibabacloud_bailian20231229.client import Client as bailian20231229Client
from alibabacloud_tea_openapi import models as open_api_models
from alibabacloud_tea_util import models as util_models
from alibabacloud_tea_util.client import Client as UtilClient


def create_client() -> bailian20231229Client:
    """创建并配置阿里云百炼客户端"""
    config = open_api_models.Config(
        access_key_id=os.environ.get('ALIBABA_CLOUD_ACCESS_KEY_ID'),
        access_key_secret=os.environ.get('ALIBABA_CLOUD_ACCESS_KEY_SECRET')
    )
    config.endpoint = 'bailian.cn-beijing.aliyuncs.com'
    return bailian20231229Client(config)


def retrieve_index(client, workspace_id: str, index_id: str, query: str):
    """在指定的知识库中检索信息"""
    headers = {}
    retrieve_request = bailian_20231229_models.RetrieveRequest(
        index_id=index_id,
        query=query
    )
    runtime = util_models.RuntimeOptions()
    return client.retrieve_with_options(workspace_id, retrieve_request, headers, runtime)


def main():
    # 创建客户端
    client = create_client()

    # 配置参数
    workspace_id = os.environ.get('WORKSPACE_ID')
    index_id = 'your_index_id'  # 替换为实际的知识库ID
    query = '苏州企业参加境外展会补贴政策'

    # 执行检索
    response = retrieve_index(client, workspace_id, index_id, query)

    # 输出结果
    result = UtilClient.to_jsonstring(response.body)
    print(result)


if __name__ == '__main__':
    main()
```

---

## 七、API 接口设计

### 7.1 接口清单

| 方法 | 路径 | 说明 | 权限 |
| :--- | :--- | :--- | :--- |
| POST | `/api/v1/rag/subsidy/chat` | 补贴咨询问答 | Public |
| POST | `/api/v1/rag/exhibition/recommend` | 展会智能推荐 | Public |
| GET | `/api/v1/rag/conversations/{id}` | 获取对话历史 | User |
| DELETE | `/api/v1/rag/conversations/{id}` | 删除对话 | User |

### 7.2 补贴咨询问答接口

```
POST /api/v1/rag/subsidy/chat
```

**请求参数**

```json
{
  "question": "苏州企业参加 Bauma 2025 能补贴多少？",
  "conversation_id": "conv_abc123",
  "user_region": "江苏省苏州市"
}
```

| 参数 | 类型 | 必填 | 说明 |
| :--- | :--- | :--- | :--- |
| question | string | 是 | 用户问题 |
| conversation_id | string | 否 | 对话ID，用于多轮对话 |
| user_region | string | 否 | 用户所在地区，优化检索 |

**响应示例**

```json
{
  "code": 200,
  "message": "success",
  "data": {
    "conversation_id": "conv_abc123",
    "request_id": "17316EA2-1F4D-55AC-8872-53F6F1XXXXXX",
    "answer": "根据知识库检索结果：\n\n**来源 1** (苏州市中小企业国际市场开拓资金管理办法, 相关度: 0.92):\n对参加境外重点展会的中小企业，给予展位费50%-70%的补贴，最高不超过30万元...\n\n---\n*如需更详细的咨询，请联系桦盛客服。*",
    "sources": [
      {
        "title": "苏州市中小企业国际市场开拓资金管理办法",
        "doc_name": "苏州市商务局政策文件",
        "score": 0.92,
        "snippet": "对参加境外重点展会的中小企业，给予展位费50%-70%的补贴..."
      }
    ],
    "suggested_actions": [
      {
        "type": "download",
        "label": "下载申请材料包",
        "requires_login": true
      },
      {
        "type": "contact",
        "label": "咨询桦盛客服",
        "requires_login": false
      }
    ]
  }
}
```

### 7.3 展会推荐接口

```
POST /api/v1/rag/exhibition/recommend
```

**请求参数**

```json
{
  "user_profile": "江苏苏州，主营矿山机械出口，年营收5000万",
  "preferences": "希望开拓东南亚市场",
  "limit": 5
}
```

**响应示例**

```json
{
  "code": 200,
  "data": {
    "recommendations": [
      {
        "id": 1001,
        "name": "Mining Indonesia 2025",
        "date": "2025-09-10",
        "location": "雅加达",
        "match_score": 0.95,
        "match_reason": "印尼是东南亚最大矿业市场，该展会是区域内最具影响力的矿业展",
        "subsidy_available": true,
        "estimated_subsidy": "展位费50%，最高15万"
      }
    ]
  }
}
```

---

## 八、数据库设计

### 8.1 对话记录表

```sql
-- RAG 对话表
CREATE TABLE rag_conversations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES users(id),
    conversation_type VARCHAR(50) NOT NULL,  -- 'subsidy', 'exhibition'
    title VARCHAR(255),
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- RAG 消息表
CREATE TABLE rag_messages (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    conversation_id UUID REFERENCES rag_conversations(id) ON DELETE CASCADE,
    role VARCHAR(20) NOT NULL,  -- 'user', 'assistant'
    content TEXT NOT NULL,
    sources JSONB,  -- 存储来源信息
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- 索引
CREATE INDEX idx_rag_conversations_user ON rag_conversations(user_id);
CREATE INDEX idx_rag_messages_conversation ON rag_messages(conversation_id);
```

### 8.2 知识库同步记录表（Phase 4）

```sql
-- 百炼知识库同步记录
CREATE TABLE bailian_sync_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    index_id VARCHAR(100) NOT NULL,
    operation VARCHAR(50) NOT NULL,  -- 'add', 'update', 'delete', 'rebuild'
    file_count INT DEFAULT 0,
    status VARCHAR(20) NOT NULL,  -- 'pending', 'processing', 'completed', 'failed'
    job_id VARCHAR(100),
    error_message TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMPTZ
);
```

---

## 九、知识库运营（Phase 4）

### 9.1 文档管理流程

```
┌─────────────┐     ┌─────────────┐     ┌─────────────┐
│  政策收集    │ ──→ │  文档整理    │ ──→ │  上传百炼    │
│  (运营团队)  │     │  (标准化)    │     │  (API/控制台)│
└─────────────┘     └─────────────┘     └─────────────┘
                           │
                    ┌──────▼──────┐
                    │  元数据标注  │
                    │ - 省份      │
                    │ - 有效期    │
                    │ - 补贴类型  │
                    └─────────────┘
```

### 9.2 文档元数据规范

| 字段 | 类型 | 说明 | 示例 |
| :--- | :--- | :--- | :--- |
| province | string | 省份 | "江苏省" |
| city | string | 城市 | "苏州市" |
| policy_type | string | 政策类型 | "参展补贴" |
| valid_from | date | 生效日期 | "2024-01-01" |
| valid_to | date | 失效日期 | "2025-12-31" |
| max_amount | number | 最高补贴金额 | 300000 |
| subsidy_ratio | string | 补贴比例 | "50%-70%" |

### 9.3 定期更新任务

```python
# app/tasks/knowledge_tasks.py
from celery import shared_task
from app.ai.bailian import BailianClient

@shared_task
def check_expired_policies():
    """检查并标记过期政策"""
    # 每周执行，检查即将过期的政策文档
    pass

@shared_task
def sync_new_policies():
    """同步新政策到知识库"""
    # 每日执行，检查是否有新政策需要入库
    pass

@shared_task
def rebuild_index_weekly():
    """每周重建索引优化检索效果"""
    client = BailianClient()
    for index_id in ["subsidy_policies", "exhibition_info"]:
        client.submit_index_job(index_id)
```

---

## 十、监控与优化（Phase 4）

### 10.1 关键指标

| 指标 | 说明 | 目标值 |
| :--- | :--- | :--- |
| 检索延迟 | Retrieve API 响应时间 | < 500ms |
| 回答延迟 | 完整问答响应时间 | < 3s |
| 检索命中率 | 返回结果 score > 0.5 的比例 | > 80% |
| 用户满意度 | 用户反馈好评率 | > 90% |

### 10.2 日志记录

```python
# 记录每次 RAG 调用
{
    "timestamp": "2025-01-15T10:30:00Z",
    "conversation_id": "conv_abc123",
    "question": "苏州企业参展补贴",
    "retrieve_results_count": 8,
    "top_score": 0.92,
    "web_search_used": true,
    "response_time_ms": 2100,
    "user_feedback": null
}
```

### 10.3 优化策略

1. **检索优化**
   - 定期分析低分检索，优化文档分块
   - 根据用户反馈调整 `rerank_min_score`

2. **Prompt 优化**
   - A/B 测试不同 Prompt 模板
   - 收集用户反馈持续迭代

3. **知识库维护**
   - 定期清理过期文档
   - 补充高频问题相关内容

---

## 十一、环境变量配置

```bash
# 阿里云百炼配置（必需）
ALIBABA_CLOUD_ACCESS_KEY_ID=your-access-key-id
ALIBABA_CLOUD_ACCESS_KEY_SECRET=your-access-key-secret
WORKSPACE_ID=your-workspace-id

# DashScope API 配置（智能体应用调用）
DASHSCOPE_API_KEY=sk-xxx
BAILIAN_APP_ID=your-app-id

# 知识库ID配置
BAILIAN_SUBSIDY_INDEX_ID=subsidy_policies_index
BAILIAN_EXHIBITION_INDEX_ID=exhibition_info_index
BAILIAN_CASES_INDEX_ID=application_cases_index
BAILIAN_FAQ_INDEX_ID=faq_knowledge_index
```

---

## 十二、附录

### 12.1 阿里云百炼 SDK 安装

```bash
# 知识库 API（Retrieve 等）
pip install alibabacloud_bailian20231229
pip install alibabacloud_tea_openapi
pip install alibabacloud_tea_util

# 智能体应用 API（Application.call）
pip install -U dashscope
```

### 12.2 请求参数说明

| 参数名 | 类型 | 必填 | 说明 |
|--------|------|------|------|
| IndexId | string | 是 | 知识库ID |
| WorkspaceId | string | 是 | 业务空间ID |
| Query | string | 是 | 检索查询语句 |

### 12.3 响应结构说明

| 字段 | 类型 | 说明 |
|------|------|------|
| Status | string | 状态码 |
| Message | string | 响应消息 |
| RequestId | string | 请求ID |
| Code | string | 响应代码 |
| Success | string | 是否成功 |
| Data.Nodes | array | 检索到的文本切片列表 |

#### Nodes 节点结构

| 字段 | 类型 | 说明 |
|------|------|------|
| Score | float | 相关性得分 |
| Text | string | 文本切片内容 |
| Metadata | object | 元数据信息 |

#### Metadata 字段说明

| 字段 | 说明 |
|------|------|
| doc_id | 文档ID |
| doc_name | 文档名称 |
| title | 标题 |
| content | 内容 |
| workspace_id | 业务空间ID |
| pipeline_id | 知识库ID |

### 12.4 错误码

| 错误码 | 说明 |
| :--- | :--- |
| 50010 | 百炼知识库检索失败 |
| 50011 | 百炼知识库不存在 |
| 50014 | 对话历史获取失败 |

### 12.5 智能体应用调用示例

#### 12.5.1 基础调用

```python
import os
from http import HTTPStatus
from dashscope import Application

response = Application.call(
    api_key=os.getenv("DASHSCOPE_API_KEY"),
    app_id='YOUR_APP_ID',
    prompt='苏州企业参加 Bauma 2025 能补贴多少？'
)

if response.status_code != HTTPStatus.OK:
    print(f'request_id={response.request_id}')
    print(f'code={response.status_code}')
    print(f'message={response.message}')
else:
    print(response.output.text)
```

#### 12.5.2 多轮对话

```python
import os
from http import HTTPStatus
from dashscope import Application

# 第一轮对话
response = Application.call(
    api_key=os.getenv("DASHSCOPE_API_KEY"),
    app_id='YOUR_APP_ID',
    prompt='苏州企业参加境外展会有什么补贴？'
)

if response.status_code == HTTPStatus.OK:
    # 第二轮对话，使用 session_id 保持上下文
    response_next = Application.call(
        api_key=os.getenv("DASHSCOPE_API_KEY"),
        app_id='YOUR_APP_ID',
        prompt='申请流程是什么？',
        session_id=response.output.session_id
    )

    if response_next.status_code == HTTPStatus.OK:
        print(response_next.output.text)
```

#### 12.5.3 流式输出

```python
import os
from http import HTTPStatus
from dashscope import Application

responses = Application.call(
    api_key=os.getenv("DASHSCOPE_API_KEY"),
    app_id='YOUR_APP_ID',
    prompt='苏州企业参加境外展会有什么补贴？',
    stream=True,
    incremental_output=True
)

for response in responses:
    if response.status_code == HTTPStatus.OK:
        print(response.output.text, end='')
```

#### 12.5.4 指定知识库检索

```python
import os
from http import HTTPStatus
from dashscope import Application

response = Application.call(
    api_key=os.getenv("DASHSCOPE_API_KEY"),
    app_id='YOUR_APP_ID',
    prompt='江苏省企业参展补贴政策',
    rag_options={
        "pipeline_ids": ["YOUR_PIPELINE_ID"],
        "metadata_filter": {
            "province": "江苏省"
        }
    }
)

if response.status_code == HTTPStatus.OK:
    print(response.output.text)
```

#### 12.5.5 深度思考模式（流式）

```python
import os
from http import HTTPStatus
from dashscope import Application

response = Application.call(
    api_key=os.getenv('DASHSCOPE_API_KEY'),
    app_id='YOUR_APP_ID',
    prompt='分析苏州企业参加 Bauma 2025 的补贴政策',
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
                print(f"[思考] {thought.thought}", end="", flush=True)
                reasoning_content.append(thought.thought)
            elif thought.action_type == 'agentRag':
                print(f"[检索] {thought.observation[:100]}...", flush=True)

    # 处理回答内容
    if chunk.output.text:
        print(chunk.output.text, end="", flush=True)
        answer_content += chunk.output.text
```

### 12.6 注意事项

1. 子账号只能检索自己已加入的业务空间中的知识库
2. 若返回结果包含较多干扰信息，可在请求时传入 `SearchFilters` 设置检索条件（如标签筛选）以排除干扰信息
3. 知识库ID可通过 `CreateIndex` 接口返回的 `Data.Id` 获取，也可在阿里云百炼控制台的知识库页面获取
4. **API Key 安全**: 不建议在生产环境中直接将 API Key 硬编码到代码中，建议使用环境变量
5. **知识库优先级**: 若同时在应用内关联知识库和 API 调用时传入知识库ID，只会检索 API 调用时传入的知识库
6. **深度思考**: 使用深度思考模型时，建议使用流式输出方式以降低超时风险
7. **SDK版本**: 使用知识库功能时，建议 dashscope SDK 版本 >= 1.20.11

### 12.7 参考文档

- [阿里云百炼知识库 API 指南](https://www.alibabacloud.com/help/zh/model-studio/rag-knowledge-base-api-guide)
- [百炼 Python SDK](https://github.com/aliyun/alibabacloud-python-sdk)

---

## 十三、阿里云百炼 RAG 界面分析（参考）

### 13.1 问答界面概览

阿里云百炼RAG服务提供了一个完整的问答交互界面，包含以下核心区域：

```
┌─────────────────────────────────────────────────────────────────┐
│                         顶部工具栏                               │
│                                        [设置] [其他功能]         │
├─────────────────────────────────────────────────────────────────┤
│                                                                 │
│                    ┌──────────────────────┐                     │
│                    │  用户问题（右侧气泡）   │                     │
│                    └──────────────────────┘                     │
│                                                                 │
│  ┌─────────────────────────────────────────────────────────┐   │
│  │  AI 响应区域                                              │   │
│  │  ├─ [▼] Thinking（思考过程）                              │   │
│  │  ├─ [▼] 工具调用 / search_knowledgebase                  │   │
│  │  ├─ [▼] Thinking（二次推理）                              │   │
│  │  └─ 结构化回答内容                                         │   │
│  └─────────────────────────────────────────────────────────┘   │
│                                                                 │
├─────────────────────────────────────────────────────────────────┤
│  [复制] [帮助] [反馈]          Input: 3154 | Output: 882        │
├─────────────────────────────────────────────────────────────────┤
│  [📎 附件] [⤢ 全屏]                              [发送]         │
│                        内容由AI生成，仅供参考                     │
└─────────────────────────────────────────────────────────────────┘
```

### 13.2 界面元素详解

#### 13.2.1 顶部工具栏

| 元素 | 功能 |
| :--- | :--- |
| 设置图标 | 配置对话参数、模型选择等 |
| 其他功能按钮 | 历史记录、导出等附加功能 |

#### 13.2.2 对话区域

**用户输入**
- 显示位置：右侧气泡
- 样式：深色/紫色背景，白色文字
- 示例：`"请找下 江苏省的补贴政策，去美国的"`

**AI 响应区域**

| 模块 | 说明 | 是否可折叠 |
| :--- | :--- | :--- |
| Thinking | 显示 AI 的推理思考过程 | ✅ 是 |
| 工具调用 | 显示调用的知识库检索操作（如 `search_knowledgebase`） | ✅ 是 |
| 回答内容 | 结构化的最终回答，支持 Markdown 渲染 | ❌ 否 |

#### 13.2.3 回答内容结构

AI 的结构化回答通常包含以下层级：

```markdown
**来源引用**
└─ 政策文件名称和出处

**重点信息**
├─ 1. 适用展会
│   ├─ 展会名称
│   ├─ 时间/地点
│   ├─ 主办方
│   └─ 联系人
├─ 2. 补贴内容
│   ├─ 补贴类型
│   └─ 申报流程
└─ 3. 申报要求

**联系方式**
├─ 电话
└─ 邮箱

**注释**（黄色背景提示框）
└─ 补充说明和注意事项
```

#### 13.2.4 底部状态栏

| 元素 | 说明 |
| :--- | :--- |
| Token 统计 | 显示本次对话的输入/输出 Token 数量（如 `Input: 3154 | Output: 882`） |
| 复制按钮 | 复制回答内容 |
| 帮助按钮 | 查看使用帮助 |
| 反馈按钮 | 提交用户反馈（详见 13.3） |

#### 13.2.5 输入框区域

| 元素 | 功能 |
| :--- | :--- |
| 附件按钮 | 上传文件作为对话上下文 |
| 全屏按钮 | 切换全屏输入模式 |
| 发送按钮 | 发送消息 |
| 免责提示 | `"内容由AI生成，仅供参考"` |

### 13.3 用户反馈弹窗（Phase 4）

点击反馈按钮后，弹出反馈收集界面：

```
┌─────────────────────────────────────────────────────────────┐
│  你要向平台反馈的问题是                                        │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  ☐ 理解问题有误          ☐ 存在事实错误                       │
│  ☐ 存在敏感/有害信息      ☐ 回复有错误                        │
│  ☐ 回复有重复            ☐ 前后回复不一致                      │
│  ☐ 回复与企业知识无关     ☐ 回复不易理解                       │
│  ☐ 其他                                                     │
│                                                             │
├─────────────────────────────────────────────────────────────┤
│  请描述具体的原因或输入你期望的回答                             │
│  ┌─────────────────────────────────────────────────────┐   │
│  │                                                     │   │
│  │              （自由文本输入区域）                      │   │
│  │                                                     │   │
│  └─────────────────────────────────────────────────────┘   │
│                                                             │
│  Request ID: 714af85f-f566-4812-bd88-6dda0ce1035e           │
│                                            [提交]           │
└─────────────────────────────────────────────────────────────┘
```

#### 13.3.1 反馈选项分类

| 类别 | 选项 | 说明 |
| :--- | :--- | :--- |
| 理解类 | 理解问题有误 | AI 未正确理解用户意图 |
| 准确性 | 存在事实错误 | 回答中包含错误信息 |
| 安全性 | 存在敏感/有害信息 | 内容可能造成不良影响 |
| 质量类 | 回复有错误 | 回答逻辑或内容有误 |
| 质量类 | 回复有重复 | 内容重复冗余 |
| 一致性 | 前后回复不一致 | 多轮对话中出现矛盾 |
| 相关性 | 回复与企业知识无关 | 未命中知识库内容 |
| 可读性 | 回复不易理解 | 表达不清晰 |
| 其他 | 其他 | 自定义反馈 |

#### 13.3.2 反馈机制设计目的

1. **结构化数据收集**：通过预设选项快速分类问题类型
2. **模型优化**：用户可输入期望的正确答案，用于后续模型微调
3. **问题追踪**：Request ID 关联具体请求，便于复现和排查

### 13.4 界面设计特点

| 特点 | 说明 |
| :--- | :--- |
| 主题配色 | 深色/浅紫色渐变，现代科技感 |
| 透明度设计 | 可折叠的思考过程，让用户了解 AI 推理链路 |
| Markdown 渲染 | 支持列表、链接、引用块等富文本格式 |
| 信息层级 | 清晰的标题、列表嵌套结构 |
| Token 可视化 | 实时显示消耗量，便于成本监控 |

---

*文档版本：v1.4*
*更新日期：2025年1月*
*技术方案：阿里云百炼知识库 + 智能体应用（全托管 RAG 服务）*
