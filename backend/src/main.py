import logging
from starlette.config import Config
from starlette.datastructures import Secret

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from starlette.middleware.sessions import SessionMiddleware
from fastapi.responses import JSONResponse

from src.routes import auth, events, forms, sponsors, settings
from src.routes import sponsor_tiers

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s - %(name)s - %(levelname)s - %(message)s",
    datefmt="%Y-%m-%d %H:%M:%S",
)

config = Config(".env")
APP_ENV = config("APP_ENV")
SESSION_SECRET = config("SESSION_SECRET", cast=Secret)
FRONTEND_URL = config("FRONTEND_URL").rstrip("/")

allowed_origins = [FRONTEND_URL]


if APP_ENV not in {"dev", "staging", "prod"}:
    raise RuntimeError("Invalid application environment, must be 'dev', 'staging' or 'prod'")
if len(str(SESSION_SECRET)) < 32:
    raise RuntimeError("SESSION_SECRET must be at least 32 characters long")

if APP_ENV == "prod":
    allowed_origins.append(
        FRONTEND_URL.replace("https://", "https://www.", 1)
    )

app = FastAPI(title="Olympics API", version="1.0")


@app.get("/")
def root():
    """If you see this, the app is running."""
    return {"message": "Olympics API", "events": "/api/events/", "health": "/api/health"}


@app.get("/api/health")
def health():
    return {"status": "ok"}



app.add_middleware(
    SessionMiddleware,
    secret_key=str(SESSION_SECRET),
    https_only=(APP_ENV != "dev"),
    same_site="lax",
)


@app.exception_handler(Exception)
async def catch_all_exceptions(request, exc):
    logging.error("Unhandled exception", exc_info=exc)

    return JSONResponse(
        {
            "error": str(exc) if APP_ENV == "dev"
            else "Internal server error"
        },
        status_code=500,
    )


# Routers
app.include_router(auth.router)
app.include_router(sponsors.router)
app.include_router(sponsor_tiers.router)
app.include_router(settings.router)
app.include_router(events.router)
app.include_router(forms.router)
# Google Sheets authorization remains disabled. If needed, import the router
# and enable it only outside staging.


# Apply CORS globally, including unhandled error responses
app = CORSMiddleware(
    app=app,
    allow_origins=allowed_origins,
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)
