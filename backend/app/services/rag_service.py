import os
from http import HTTPStatus
from dashscope import Application
from app.config import settings


def rag_answer(question: str, session_id: str = None) -> dict:
    """调用百炼智能体应用问答（知识库检索 + LLM 生成一体化）"""
    kwargs = {
        "api_key": settings.DASHSCOPE_API_KEY,
        "app_id": settings.BAILIAN_APP_ID,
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
