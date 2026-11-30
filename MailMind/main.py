
import os
from pathlib import Path

from dotenv import load_dotenv

# Load environment variables from MailMind/.env
BASE_DIR = Path(__file__).resolve().parent
load_dotenv(BASE_DIR / ".env")

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from starlette.middleware.sessions import SessionMiddleware

# Import API routers
from app.api.ai import router as ai_router
from app.api.auth import router as auth_router
from app.api.gmail import router as gmail_router
from app.api.calendar import router as calendar_router
from app.api.assistant import router as assistant_router


# Initialize FastAPI
app = FastAPI(
    title="MailMind API",
    description="AI-powered Gmail and Google Calendar assistant",
    version="1.0.0"
)


# Session middleware for Google OAuth
app.add_middleware(
    SessionMiddleware,
    secret_key=os.getenv(
        "SESSION_SECRET_KEY",
        "mailmind-development-session-key"
    ),
    same_site="lax",
    https_only=False
)


# CORS configuration for Flutter Web
app.add_middleware(
    CORSMiddleware,
    allow_origin_regex=r"https?://(localhost|127\.0\.0\.1)(:\d+)?",
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# Register API routers
app.include_router(ai_router)
app.include_router(auth_router)
app.include_router(gmail_router)
app.include_router(calendar_router)
app.include_router(assistant_router)


# Root endpoint
@app.get("/")
async def root():
    return {
        "success": True,
        "message": "MailMind API is running",
        "services": [
            "AI",
            "Google Authentication",
            "Gmail",
            "Google Calendar"
        ]
    }


# Health endpoint
@app.get("/health")
async def health():
    return {
        "status": "healthy",
        "application": "MailMind"
    }

