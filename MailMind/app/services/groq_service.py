
import os

from dotenv import load_dotenv
from groq import AsyncGroq

load_dotenv()

API_KEY = os.getenv("GROQ_API_KEY")
MODEL_NAME = os.getenv("GROQ_MODEL", "openai/gpt-oss-20b")

if not API_KEY:
    raise RuntimeError("GROQ_API_KEY is missing from the .env file")

# Disable automatic retries so failed requests don't keep waiting.
client = AsyncGroq(
    api_key=API_KEY,
    max_retries=0,
    timeout=30.0
)


async def generate_response(prompt: str) -> str:
    try:
        completion = await client.chat.completions.create(
            model=MODEL_NAME,
            messages=[
                {
                    "role": "system",
                    "content": (
                        "You are MailMind, an intelligent email and "
                        "calendar assistant. Be accurate, helpful, "
                        "and concise."
                    )
                },
                {
                    "role": "user",
                    "content": prompt
                }
            ]
        )

        result = completion.choices[0].message.content

        if not result:
            raise RuntimeError("Groq returned an empty response")

        return result

    except Exception as error:
        print(f"Groq API error: {error}")
        raise RuntimeError("Failed to generate AI response") from error
