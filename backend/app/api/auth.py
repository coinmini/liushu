import httpx
from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel
from sqlalchemy.orm import Session

from app.config import settings
from app.database import get_db
from app.models import User
from app.auth import hash_password, verify_password, create_token

router = APIRouter()


class RegisterRequest(BaseModel):
    phone: str
    password: str
    nickname: str = ""


class LoginRequest(BaseModel):
    phone: str
    password: str


class WxLoginRequest(BaseModel):
    code: str
    nickname: str = ""


class AuthResponse(BaseModel):
    user_id: str
    token: str
    nickname: str


@router.post("/register", response_model=AuthResponse)
def register(req: RegisterRequest, db: Session = Depends(get_db)):
    """用户注册"""
    existing = db.query(User).filter(User.phone == req.phone).first()
    if existing:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="该手机号已注册")

    user = User(
        phone=req.phone,
        password_hash=hash_password(req.password),
        nickname=req.nickname or req.phone[-4:],
    )
    db.add(user)
    db.commit()
    db.refresh(user)

    return AuthResponse(
        user_id=str(user.id),
        token=create_token(user.id),
        nickname=user.nickname,
    )


@router.post("/login", response_model=AuthResponse)
def login(req: LoginRequest, db: Session = Depends(get_db)):
    """用户登录"""
    user = db.query(User).filter(User.phone == req.phone).first()
    if not user or not verify_password(req.password, user.password_hash):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="手机号或密码错误")

    return AuthResponse(
        user_id=str(user.id),
        token=create_token(user.id),
        nickname=user.nickname,
    )


@router.post("/wx-login", response_model=AuthResponse)
async def wx_login(req: WxLoginRequest, db: Session = Depends(get_db)):
    """微信小程序登录：code → openid → 自动注册/登录 → 返回 JWT"""

    # 1. 用 code 换取 openid
    async with httpx.AsyncClient() as client:
        resp = await client.get(
            "https://api.weixin.qq.com/sns/jscode2session",
            params={
                "appid": settings.WX_APP_ID,
                "secret": settings.WX_APP_SECRET,
                "js_code": req.code,
                "grant_type": "authorization_code",
            },
        )
    data = resp.json()

    if "openid" not in data:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail=f"微信登录失败: {data.get('errmsg', '未知错误')}",
        )

    openid = data["openid"]

    # 2. 查找或创建用户
    user = db.query(User).filter(User.wx_openid == openid).first()
    if not user:
        user = User(
            wx_openid=openid,
            nickname=req.nickname or "微信用户",
        )
        db.add(user)
        db.commit()
        db.refresh(user)

    # 3. 签发 JWT
    return AuthResponse(
        user_id=str(user.id),
        token=create_token(user.id),
        nickname=user.nickname or "微信用户",
    )
