# 阿里云 OSS 使用说明

本文档列出项目中所有使用阿里云 OSS 的模块和相关配置。

---

## 一、OSS 配置

### 1.1 环境变量

**文件**: `backend/.env`

```bash
# 阿里云 OSS 配置
OSS_ENDPOINT=oss-cn-beijing.aliyuncs.com    # OSS Endpoint
OSS_BUCKET=huasheng-news                  # Bucket 名称
OSS_ACCESS_KEY=<your_access_key>            # AccessKey ID
OSS_ACCESS_SECRET=<your_access_secret>      # AccessKey Secret
OSS_CDN_DOMAIN=                              # CDN 加速域名（可选）
```

### 1.2 配置类

**文件**: `backend/app/config.py`

```python
# Aliyun OSS
OSS_ENDPOINT: Optional[str] = None
OSS_BUCKET: Optional[str] = None
OSS_ACCESS_KEY: Optional[str] = None
OSS_ACCESS_SECRET: Optional[str] = None
OSS_CDN_DOMAIN: Optional[str] = None  # CDN 加速域名（可选）
```

### 1.3 依赖包

**文件**: `backend/requirements.txt`

```
oss2>=2.18.0
```

---

## 二、OSS 核心服务

### 2.1 服务实现

**文件**: `backend/app/services/oss_service.py`

核心类 `OSSService` 提供以下方法：

| 方法 | 说明 |
|------|------|
| `is_available` | 检查 OSS 服务是否可用（配置是否完整） |
| `upload_file(local_path, oss_key)` | 上传本地文件到 OSS |
| `upload_bytes(data, oss_key, content_type)` | 上传字节数据到 OSS |
| `delete_file(oss_key)` | 删除 OSS 文件 |

**URL 构建逻辑**：
- 优先使用 CDN 域名：`https://{CDN_DOMAIN}/{oss_key}`
- 无 CDN 时使用默认域名：`https://{BUCKET}.{ENDPOINT}/{oss_key}`

---

## 三、使用模块

### 3.1 每日播报模块（音频上传）

**业务文件**: `backend/app/services/broadcast_service.py`

**功能**: 将 TTS 生成的每日播报音频上传到 OSS

**OSS 路径**: `audio/broadcast/broadcast_YYYY-MM-DD.mp3`

**代码位置**:
```python
# 第 140-145 行
if self.oss.is_available:
    oss_key = f"audio/broadcast/{filename}"
    url = self.oss.upload_bytes(audio_data, oss_key, content_type="audio/mpeg")
```

---

### 3.2 展览图片模块（照片墙）

**业务文件**: `backend/app/api/v1/admin.py`

**API 接口**: `POST /api/v1/admin/galleries/upload`

**功能**: 上传展览照片和缩略图

**OSS 路径**:
- 原图: `gallery/{uuid}.{ext}`
- 缩略图: `gallery/thumb_{uuid}.{ext}`

**代码位置**:
```python
# 第 404-406 行
oss_service = OSSService()
image_url = oss_service.upload_bytes(content, image_key, file.content_type)
thumbnail_url = oss_service.upload_bytes(thumb_content, thumb_key, file.content_type)
```

---

### 3.3 报告图片模块

**业务文件**: `backend/app/api/v1/admin.py`

**API 接口**: `POST /api/v1/admin/reports/{report_id}/images`

**功能**: 上传行业报告相关图片

**OSS 路径**: `reports/{uuid}.{ext}`

**代码位置**:
```python
# 第 725-726 行
oss_service = OSSService()
image_url = oss_service.upload_bytes(content, oss_key, file.content_type)
```

---

## 四、脚本工具

### 4.1 播报上传脚本

**文件**: `backend/scripts/upload_broadcast_to_oss.py`

**功能**:
- 生成完整播报（新闻查询 → 文稿生成 → TTS 合成 → 数据库保存）
- 上传本地音频到 OSS
- 批量上传所有本地音频

**使用方式**:
```bash
# 生成今天的播报
python scripts/upload_broadcast_to_oss.py --generate

# 上传指定日期的音频到 OSS
python scripts/upload_broadcast_to_oss.py --upload 2026-01-11

# 批量上传所有本地音频
python scripts/upload_broadcast_to_oss.py --upload-all
```

### 4.2 测试脚本

**文件**: `backend/test_tts_oss.py`

**功能**: 测试 TTS 语音合成和 OSS 上传功能

---

## 五、文件存储路径汇总

| 模块 | 文件类型 | OSS 路径前缀 | 示例 |
|------|----------|-------------|------|
| 每日播报 | MP3 音频 | `audio/broadcast/` | `audio/broadcast/broadcast_2026-01-17.mp3` |
| 展览图片 | 图片原图 | `gallery/` | `gallery/abc123.jpg` |
| 展览图片 | 缩略图 | `gallery/` | `gallery/thumb_abc123.jpg` |
| 行业报告 | 图片 | `reports/` | `reports/xyz789.png` |

---

## 六、相关文件清单

### 核心实现
| 文件 | 说明 |
|------|------|
| `backend/app/config.py` | OSS 配置定义 |
| `backend/app/services/oss_service.py` | OSS 服务封装 |

### 业务调用
| 文件 | 说明 |
|------|------|
| `backend/app/services/broadcast_service.py` | 播报服务（音频上传） |
| `backend/app/api/v1/admin.py` | 管理 API（图片上传） |

### 脚本工具
| 文件 | 说明 |
|------|------|
| `backend/scripts/upload_broadcast_to_oss.py` | 播报上传脚本 |
| `backend/test_tts_oss.py` | TTS+OSS 测试脚本 |
| `backend/test_broadcast_flow.py` | 播报流程测试 |

### 配置文件
| 文件 | 说明 |
|------|------|
| `backend/.env` | 实际配置（不提交 Git） |
| `backend/.env.example` | 配置示例模板 |
| `backend/requirements.txt` | 依赖包（oss2>=2.18.0） |

---

## 七、注意事项

1. **安全**: OSS 密钥只能存放在 `.env` 文件中，禁止提交到 Git
2. **CDN**: 建议配置 CDN 域名以加速访问
3. **可用性检查**: 调用 OSS 前应先检查 `oss_service.is_available`
4. **错误处理**: OSS 上传失败时会返回 `None`，需做好降级处理
