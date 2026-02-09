# 阿里云短信服务 API 文档

## 目录

- [1. 概述](#1-概述)
- [2. 接口说明](#2-接口说明)
- [3. 环境准备](#3-环境准备)
- [4. 凭据配置](#4-凭据配置)
- [5. 请求参数](#5-请求参数)
- [6. 返回参数](#6-返回参数)
- [7. Python SDK 使用示例](#7-python-sdk-使用示例)
- [8. HTTP 请求示例](#8-http-请求示例)
- [9. 错误处理](#9-错误处理)
- [10. 注意事项](#10-注意事项)

---

## 1. 概述

阿里云短信服务（Short Message Service）是阿里云提供的一种通信服务，支持向国内外手机号码发送短信。

### 主要功能

- **单发短信**：向单个手机号发送短信
- **群发短信**：向多个手机号（单次最多 1000 个）发送相同签名、相同模板变量的短信
- **批量短信**：使用 `SendBatchSms` 接口向多个手机号发送不同签名、不同模板变量的短信（单次最多 100 个）

### 服务地址

| 地域 | Endpoint |
|------|----------|
| 中国站 | `dysmsapi.aliyuncs.com` |

---

## 2. 接口说明

### SendSms 接口

用于向指定手机号码发送短信。

| 属性 | 值 |
|------|-----|
| 接口名称 | SendSms |
| API 版本 | 2017-05-25 |
| 请求风格 | RPC |
| 请求方式 | POST/GET（推荐 POST） |
| QPS 限制 | 5000/秒/用户 |

---

## 3. 环境准备

### Python 环境要求

- Python >= 3.7

### 安装依赖

```bash
pip install alibabacloud_dysmsapi20170525==4.4.0
```

或创建 `requirements.txt`：

```
alibabacloud_dysmsapi20170525==4.4.0
```

然后执行：

```bash
pip install -r requirements.txt
```

---

## 4. 凭据配置

### 方式一：环境变量配置（推荐）

设置以下环境变量：

```bash
export ALIBABA_CLOUD_ACCESS_KEY_ID=<your_access_key_id>
export ALIBABA_CLOUD_ACCESS_KEY_SECRET=<your_access_key_secret>
```

### 方式二：配置文件

在 `~/.alibabacloud/credentials` 文件中配置：

```ini
[default]
type = access_key
access_key_id = <your_access_key_id>
access_key_secret = <your_access_key_secret>
```

### 方式三：RAM 角色（生产环境推荐）

使用 ECS 实例 RAM 角色或其他 RAM 角色方式，无需硬编码 AK/SK。

详细配置请参阅：[管理访问凭据](https://help.aliyun.com/zh/sdk/developer-reference/v2-manage-python-access-credentials)

---

## 5. 请求参数

| 参数名 | 类型 | 必填 | 描述 | 示例值 |
|--------|------|------|------|--------|
| PhoneNumbers | string | 是 | 接收短信的手机号码。支持多个号码，用逗号分隔（最多1000个） | `1390000****` |
| SignName | string | 是 | 短信签名名称。需在控制台申请并审核通过 | `阿里云` |
| TemplateCode | string | 是 | 短信模板 Code。需在控制台申请并审核通过 | `SMS_15305****` |
| TemplateParam | string | 否 | 模板变量值，JSON 字符串格式。模板含变量时必填 | `{"name":"张三","number":"1390000****"}` |
| SmsUpExtendCode | string | 否 | 上行短信扩展码 | `90999` |
| OutId | string | 否 | 外部流水扩展字段 | `abcdefgh` |

### 参数详解

#### PhoneNumbers

- 国内短信：`1390000****`
- 国际短信：`国际区号+号码`，如 `8521234****`
- 多个号码用英文逗号分隔：`139****0001,139****0002`

#### SignName

短信签名是出现在短信内容开头的标识，如【阿里云】。需要在阿里云短信控制台申请审核。

#### TemplateCode

短信模板的唯一标识，格式为 `SMS_` 开头。需要在控制台创建并审核通过。

#### TemplateParam

当模板内容包含变量时使用，传入 JSON 格式字符串：

```json
{"code":"1234"}
{"name":"张三","amount":"100"}
```

---

## 6. 返回参数

| 参数名 | 类型 | 描述 | 示例值 |
|--------|------|------|--------|
| Code | string | 请求状态码，`OK` 表示成功 | `OK` |
| Message | string | 状态码描述 | `OK` |
| BizId | string | 发送回执 ID，可用于查询发送状态 | `9006197469364984****` |
| RequestId | string | 请求唯一标识 | `F655A8D5-B967-440B-8683-DAD6FF8DE990` |

### 返回示例

```json
{
  "Code": "OK",
  "Message": "OK",
  "BizId": "9006197469364984****",
  "RequestId": "F655A8D5-B967-440B-8683-DAD6FF8DE990"
}
```

---

## 7. Python SDK 使用示例

### 完整代码示例

```python
# -*- coding: utf-8 -*-
import os
import sys
import json
from typing import List

from alibabacloud_dysmsapi20170525.client import Client as Dysmsapi20170525Client
from alibabacloud_credentials.client import Client as CredentialClient
from alibabacloud_tea_openapi import models as open_api_models
from alibabacloud_dysmsapi20170525 import models as dysmsapi_20170525_models
from alibabacloud_tea_util import models as util_models
from alibabacloud_tea_util.client import Client as UtilClient


class SmsSender:
    """阿里云短信发送类"""

    def __init__(self):
        self.client = self._create_client()

    @staticmethod
    def _create_client() -> Dysmsapi20170525Client:
        """
        使用凭据初始化 Client
        @return: Dysmsapi20170525Client
        """
        # 使用默认凭据链（环境变量、配置文件等）
        credential = CredentialClient()
        config = open_api_models.Config(credential=credential)
        config.endpoint = 'dysmsapi.aliyuncs.com'
        return Dysmsapi20170525Client(config)

    def send_sms(
        self,
        phone_numbers: str,
        sign_name: str,
        template_code: str,
        template_param: dict = None
    ) -> dict:
        """
        发送短信

        Args:
            phone_numbers: 手机号码，多个用逗号分隔
            sign_name: 短信签名
            template_code: 短信模板 Code
            template_param: 模板参数字典

        Returns:
            API 响应结果
        """
        # 构建请求对象
        send_sms_request = dysmsapi_20170525_models.SendSmsRequest(
            phone_numbers=phone_numbers,
            sign_name=sign_name,
            template_code=template_code,
            template_param=json.dumps(template_param) if template_param else None
        )

        # 运行时配置
        runtime = util_models.RuntimeOptions()

        try:
            resp = self.client.send_sms_with_options(send_sms_request, runtime)
            return {
                'success': True,
                'code': resp.body.code,
                'message': resp.body.message,
                'biz_id': resp.body.biz_id,
                'request_id': resp.body.request_id
            }
        except Exception as error:
            return {
                'success': False,
                'error_message': getattr(error, 'message', str(error)),
                'recommend': getattr(error, 'data', {}).get('Recommend', '')
            }


# 使用示例
if __name__ == '__main__':
    sender = SmsSender()

    # 发送验证码短信
    result = sender.send_sms(
        phone_numbers='1390000****',
        sign_name='阿里云短信测试',
        template_code='SMS_154950909',
        template_param={'code': '1234'}
    )

    print(json.dumps(result, ensure_ascii=False, indent=2))
```

### 异步发送示例

```python
import asyncio

async def send_sms_async():
    """异步发送短信"""
    credential = CredentialClient()
    config = open_api_models.Config(credential=credential)
    config.endpoint = 'dysmsapi.aliyuncs.com'
    client = Dysmsapi20170525Client(config)

    send_sms_request = dysmsapi_20170525_models.SendSmsRequest(
        phone_numbers='1390000****',
        sign_name='阿里云短信测试',
        template_code='SMS_154950909',
        template_param='{"code":"1234"}'
    )

    runtime = util_models.RuntimeOptions()

    try:
        resp = await client.send_sms_with_options_async(send_sms_request, runtime)
        print(json.dumps(resp, default=str, indent=2))
    except Exception as error:
        print(f"发送失败: {error.message}")

# 运行异步任务
asyncio.run(send_sms_async())
```

---

## 8. HTTP 请求示例

### 请求格式

```http
POST /?PhoneNumbers=123****4567&SignName=阿里云短信测试&TemplateCode=SMS_154950909&TemplateParam={"code":"1234"} HTTP/1.1
Host: dysmsapi.aliyuncs.com
Authorization: ACS3-HMAC-SHA256 Credential=YourAccessKeyId,SignedHeaders=host;x-acs-action;x-acs-content-sha256;x-acs-date;x-acs-signature-nonce;x-acs-version,Signature=06563a9e1b43f5dfe96b81********
x-acs-action: SendSms
x-acs-version: 2017-05-25
x-acs-signature-nonce: d410180a5abf7f********
x-acs-date: 2024-12-02T06:53:09Z
x-acs-content-sha256: e3b0c44298fc1c149afb********
```

### 必要请求头

| Header | 描述 |
|--------|------|
| Authorization | V3 版本签名认证信息 |
| x-acs-action | API 名称：`SendSms` |
| x-acs-version | API 版本：`2017-05-25` |
| x-acs-date | 请求时间（ISO 8601 格式） |
| x-acs-signature-nonce | 签名随机数 |
| x-acs-content-sha256 | 请求体的 SHA256 值 |

签名机制详见：[V3 版本签名机制](https://help.aliyun.com/document_detail/315526.html)

---

## 9. 错误处理

### 常见错误码

| Code | 描述 | 解决方案 |
|------|------|----------|
| OK | 请求成功 | - |
| isp.RAM_PERMISSION_DENY | RAM 权限不足 | 检查 RAM 用户权限 |
| isv.OUT_OF_SERVICE | 业务停机 | 检查账户余额或服务状态 |
| isv.PRODUCT_UN_SUBSCRIPT | 未开通短信服务 | 前往控制台开通服务 |
| isv.ACCOUNT_NOT_EXISTS | 账户不存在 | 检查 AccessKey 配置 |
| isv.ACCOUNT_ABNORMAL | 账户异常 | 联系客服 |
| isv.INVALID_PARAMETERS | 参数异常 | 检查请求参数 |
| isv.MOBILE_NUMBER_ILLEGAL | 手机号码格式错误 | 检查手机号格式 |
| isv.TEMPLATE_MISSING_PARAMETERS | 模板参数缺失 | 补充 TemplateParam |
| isv.BUSINESS_LIMIT_CONTROL | 业务限流 | 降低发送频率 |
| isv.INVALID_JSON_PARAM | JSON 参数格式错误 | 检查 TemplateParam 格式 |

### 错误处理示例

```python
try:
    resp = client.send_sms_with_options(send_sms_request, runtime)
    if resp.body.code == 'OK':
        print(f"发送成功，BizId: {resp.body.biz_id}")
    else:
        print(f"发送失败: {resp.body.code} - {resp.body.message}")
except Exception as error:
    print(f"请求异常: {error.message}")
    if hasattr(error, 'data') and error.data:
        print(f"诊断地址: {error.data.get('Recommend', '')}")
```

---

## 10. 注意事项

### 超时与重试

- 国内短信服务超时时间建议设置为 **≥1 秒**
- 发生超时失败时，建议先查询回执状态再判断是否重试
- 不支持幂等，需自行做好幂等控制，防止重复发送

### 计费说明

- 国内短信按运营商回执状态计费
- 调用 `SendSms` 提交成功但运营商回执失败时**不计费**
- 详细计费请参阅：[计费概述](https://help.aliyun.com/document_detail/108085.html)

### QPS 限制

- 单用户 QPS 限制：**5000/秒**
- 超过限制会被限流，请合理控制调用频率

### 安全建议

1. **生产环境不要硬编码 AK/SK**，使用环境变量或 RAM 角色
2. 定期轮换 AccessKey
3. 使用 RAM 子账户，遵循最小权限原则
4. 开启操作审计，监控 API 调用

---

## 相关链接

- [阿里云短信服务控制台](https://dysms.console.aliyun.com/)
- [API 文档](https://next.api.aliyun.com/document/Dysmsapi/2017-05-25/SendSms)
- [SDK 下载](https://next.api.aliyun.com/api-tools/sdk/Dysmsapi)
- [凭据配置指南](https://help.aliyun.com/zh/sdk/developer-reference/v2-manage-python-access-credentials)
