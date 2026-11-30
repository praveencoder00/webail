
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from app.api.email_intelligence import router as email_intelligence_router
from app.api.ai import router as ai_router
from app.api.assistant import router as assistant_router


app = FastAPI(title="MailMind API")


# CORS configuration for local development
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)


# Register API routers
app.include_router(ai_router)
app.include_router(assistant_router)
app.include_router(email_intelligence_router)


@app.get("/")
async def root():
    return {
        "message": "Welcome to MailMind API",
        "status": "running"
    }
