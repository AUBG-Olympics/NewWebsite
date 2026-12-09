from fastapi import APIRouter, Request
from starlette.responses import RedirectResponse
from src.util.auth import google
from src.util.permissions import ADMINS
from src.db.database import SessionLocal
from src.db.models.user import User
from fastapi.responses import JSONResponse
from src.util.jwt import (create_access_token, ACCESS_TOKEN_EXPIRE_MINUTES)
from starlette.config import Config

config = Config(".env")
router = APIRouter(prefix="/api/auth", tags=["Auth"])

FRONTEND_URL = config("FRONTEND_URL").rstrip("/")
GOOGLE_REDIRECT_URI = config("GOOGLE_REDIRECT_URI")
APP_ENV = config("APP_ENV")

@router.get("/login")
async def login_via_google(request: Request):
    return await google.authorize_redirect(request, GOOGLE_REDIRECT_URI)


@router.get("/callback")
async def auth_callback(request: Request):
    try:
        token_data = await google.authorize_access_token(request)
        user_info = token_data.get("userinfo")

        if not user_info:
            return JSONResponse({"error": "Failed to get user info"}, status_code=400)

        if user_info.get("email_verified") is not True:
            return JSONResponse(
                {"error": "Email address is not verified"},
                status_code=403,
            )
        db = SessionLocal()
        try:
            user = db.query(User).filter(User.email == user_info["email"]).first()
            if not user:
                user = User(
                    email=user_info["email"],
                    name=user_info["name"],
                    picture=user_info.get("picture"),
                    role="user",  # default role
                )
                if user.email in ADMINS:
                    user.role = "admin"
                db.add(user)
                db.commit()
                db.refresh(user)
            else:
                # Update user info and check admin status for existing users
                user.name = user_info["name"]
                user.picture = user_info.get("picture")
                # Update role based on ADMINS list
                if user.email in ADMINS:
                    user.role = "admin"
                else:
                    user.role = "user"
                db.commit()
                db.refresh(user)

            # Create JWT
            access_token = create_access_token({"sub": user.email, "role": user.role})

            # Create redirect response to frontend with token in URL
            redirect_url = f"{FRONTEND_URL}/admin?token={access_token}"

            response = RedirectResponse(url=redirect_url, status_code=302)

            # Also set token in HTTP-only cookie for additional security
            response.set_cookie(
                key="auth_token",
                value=access_token,
                max_age= ACCESS_TOKEN_EXPIRE_MINUTES * 60,  # 7 days
                httponly=True,
                samesite="lax",
                secure=(APP_ENV == "prod"),  # Set to True in production with HTTPS
                path="/",
            )

            return response
        finally:
            db.close()
    except Exception as e:
        print(f"ERROR in auth_callback: {str(e)}")
        import traceback

        traceback.print_exc()
        return JSONResponse(
            {
                "error": (
                    f"Authentication failed: {str(e)}"
                    if APP_ENV == "dev"
                    else "Authentication failed"
                )
            },
            status_code=500,
        )
