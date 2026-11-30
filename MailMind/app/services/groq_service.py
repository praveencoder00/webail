
import os
import logging
from pathlib import Path

from dotenv import load_dotenv
from groq import AsyncGroq


# Load .env from the webail root folder
BASE_DIR = Path(__file__).resolve().parents[3]
load_dotenv(BASE_DIR / ".env")

logger = logging.getLogger(__name__)


# Groq configuration
API_KEY = os.getenv("GROQ_API_KEY")
MODEL_NAME = os.getenv("GROQ_MODEL", "openai/gpt-oss-20b")


if not API_KEY:
    raise RuntimeError(
        "GROQ_API_KEY is missing. Check your webail/.env file."
    )


# Groq client
client = AsyncGroq(
    api_key=API_KEY,
    max_retries=0,
    timeout=30.0
)



async def generate_response(messages: list[dict]) -> str:
    try:
        completion = await client.chat.completions.create(
            model=MODEL_NAME,
            messages=messages,
            response_format={"type": "json_object"}
        )

        result = completion.choices[0].message.content

        if not result:
            raise RuntimeError("Groq returned an empty response.")

        return result.strip()

    except Exception as error:
        print(f"Groq API error: {error}")
        raise RuntimeError(
            "Failed to generate AI response"
        ) from error
