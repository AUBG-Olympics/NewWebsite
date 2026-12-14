from datetime import datetime, timedelta, timezone

import jwt
from jwt import PyJWTError
from starlette.config import Config
from starlette.datastructures import Secret

config = Config(".env")

SECRET_KEY = config("SECRET_KEY", cast=Secret)
ALGORITHM = "HS256"
ACCESS_TOKEN_EXPIRE_MINUTES = config(
    "ACCESS_TOKEN_EXPIRE_MINUTES", cast=int
)

if len(str(SECRET_KEY)) < 32:
    raise RuntimeError("SECRET_KEY must be at least 32 characters long")

if ACCESS_TOKEN_EXPIRE_MINUTES <= 0:
    raise RuntimeError("Token expiration must be positive")


def create_access_token(
    data: dict,
    expires_delta: timedelta | None = None
):
    to_encode = data.copy()

    if expires_delta is None:
        expires_delta = timedelta(
            minutes=ACCESS_TOKEN_EXPIRE_MINUTES
        )

    expire = datetime.now(timezone.utc) + expires_delta
    to_encode.update({"exp": expire})

    return jwt.encode(
        to_encode,
        str(SECRET_KEY),
        algorithm=ALGORITHM
    )


def decode_access_token(token: str):
    try:
        return jwt.decode(
            token,
            str(SECRET_KEY),
            algorithms=[ALGORITHM],
            options={"require": ["exp"]}
        )
    except PyJWTError:
        return None
