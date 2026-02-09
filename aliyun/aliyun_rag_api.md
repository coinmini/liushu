# 阿里云百炼知识库 API 调用文档

## 概述

阿里云百炼知识库提供开放的 API 接口，用于在指定知识库中检索信息并返回文本切片。

> **注意**: 本文档仅适用于文档搜索类知识库。

## 环境配置

### 必需的环境变量

```bash
export ALIBABA_CLOUD_ACCESS_KEY_ID='您的阿里云访问密钥ID'
export ALIBABA_CLOUD_ACCESS_KEY_SECRET='您的阿里云访问密钥密码'
export WORKSPACE_ID='您的阿里云百炼业务空间ID'
```

### 依赖安装

```bash
pip install alibabacloud_bailian20231229
pip install alibabacloud_tea_openapi
pip install alibabacloud_tea_util
```

## API 调用

### 创建客户端

```python
import os
from alibabacloud_bailian20231229.client import Client as bailian20231229Client
from alibabacloud_tea_openapi import models as open_api_models

def create_client() -> bailian20231229Client:
    """创建并配置阿里云百炼客户端"""
    config = open_api_models.Config(
        access_key_id=os.environ.get('ALIBABA_CLOUD_ACCESS_KEY_ID'),
        access_key_secret=os.environ.get('ALIBABA_CLOUD_ACCESS_KEY_SECRET')
    )
    config.endpoint = 'bailian.cn-beijing.aliyuncs.com'
    return bailian20231229Client(config)
```

### 检索知识库

```python
from alibabacloud_bailian20231229 import models as bailian_20231229_models
from alibabacloud_tea_util import models as util_models

def retrieve_index(client, workspace_id: str, index_id: str, query: str):
    """
    在指定的知识库中检索信息。

    参数:
        client: 百炼客户端实例
        workspace_id: 业务空间ID
        index_id: 知识库ID
        query: 检索查询语句

    返回:
        阿里云百炼服务的响应
    """
    headers = {}
    retrieve_request = bailian_20231229_models.RetrieveRequest(
        index_id=index_id,
        query=query
    )
    runtime = util_models.RuntimeOptions()
    return client.retrieve_with_options(workspace_id, retrieve_request, headers, runtime)
```

## 请求参数

| 参数名 | 类型 | 必填 | 说明 |
|--------|------|------|------|
| IndexId | string | 是 | 知识库ID |
| WorkspaceId | string | 是 | 业务空间ID |
| Query | string | 是 | 检索查询语句 |

### 请求示例

```json
{
  "IndexId": "mymxbdxxxx",
  "WorkspaceId": "llm-4u5xpd1xdjqpxxxx",
  "Query": "请介绍一下阿里云百炼手机X1。"
}
```

## 响应结构

| 字段 | 类型 | 说明 |
|------|------|------|
| Status | string | 状态码 |
| Message | string | 响应消息 |
| RequestId | string | 请求ID |
| Code | string | 响应代码 |
| Success | string | 是否成功 |
| Data.Nodes | array | 检索到的文本切片列表 |

### Nodes 节点结构

| 字段 | 类型 | 说明 |
|------|------|------|
| Score | float | 相关性得分 |
| Text | string | 文本切片内容 |
| Metadata | object | 元数据信息 |

### Metadata 字段说明

| 字段 | 说明 |
|------|------|
| doc_id | 文档ID |
| doc_name | 文档名称 |
| title | 标题 |
| content | 内容 |
| workspace_id | 业务空间ID |
| pipeline_id | 知识库ID |

### 响应示例

```json
{
  "Status": "200",
  "Message": "success",
  "RequestId": "17316EA2-1F4D-55AC-8872-53F6F1XXXXXX",
  "Data": {
    "Nodes": [
      {
        "Score": 0.6294550895690918,
        "Metadata": {
          "title": "阿里云百炼手机产品介绍",
          "doc_id": "file_0b21e0a852cd40cd9741c54fefbb61cd_10xxxxxx",
          "doc_name": "阿里云百炼系列手机产品介绍",
          "content": "阿里云百炼手机产品介绍..."
        },
        "Text": "阿里云百炼手机产品介绍..."
      }
    ]
  },
  "Code": "Success",
  "Success": "true"
}
```

## 完整示例

```python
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
    query = '您的检索问题'

    # 执行检索
    response = retrieve_index(client, workspace_id, index_id, query)

    # 输出结果
    result = UtilClient.to_jsonstring(response.body)
    print(result)


if __name__ == '__main__':
    main()
```

## 注意事项

1. 子账号只能检索自己已加入的业务空间中的知识库
2. 若返回结果包含较多干扰信息，可在请求时传入 `SearchFilters` 设置检索条件（如标签筛选）以排除干扰信息
3. 知识库ID可通过 `CreateIndex` 接口返回的 `Data.Id` 获取，也可在阿里云百炼控制台的知识库页面获取
