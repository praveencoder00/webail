
from pathlib import Path
import os

from dotenv import load_dotenv

# Load .env before importing API routers
BASE_DIR = Path(__file__).resolve().parent.parent
load_dotenv(BASE_DIR / ".env")

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from starlette.middleware.sessions import SessionMiddleware
from app.api.email_intelligence import router as email_intelligence_router
# Import API routers
from app.api.ai import router as ai_router
from app.api.assistant import router as assistant_router

from app.api.auth import router as auth_router
from app.api.gmail import router as gmail_router


# Create FastAPI application
app = FastAPI(
    title="MailMind API",
    description="AI-powered Email and Calendar Assistant",
    version="1.0.0",
)


# Session middleware for Google OAuth
session_secret = os.getenv("SESSION_SECRET")

if not session_secret:
    raise RuntimeError("SESSION_SECRET is missing from .env")

app.add_middleware(
    SessionMiddleware,
    secret_key=session_secret,
    same_site="lax",
    https_only=False,
)


# CORS configuration for Flutter web development

# CORS configuration for local development
app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://localhost:5000", "http://127.0.0.1:5000"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# Register API routers

# Register all API routers
app.include_router(ai_router)
app.include_router(assistant_router)
app.include_router(email_intelligence_router)


@app.get("/")
async def root():
    return {
        "message": "Welcome to MailMind API",
        "status": "running"
    }
app.include_router(auth_router)
app.include_router(gmail_router)


# Home endpoint
@app.get("/")
async def home():
    return {
        "message": "Welcome to MailMind API",
        "application": "MailMind",
        "status": "running",
    }


# Health check
@app.get("/health")
async def health_check():
    return {
        "status": "healthy",
        "application": "MailMind",
    }


# API information
@app.get("/api")
async def api_info():
    return {
        "message": "MailMind API is ready",
        "available_modules": [
            "AI Assistant",
            "Google Authentication",
            "Gmail Integration",
        ],
    }
