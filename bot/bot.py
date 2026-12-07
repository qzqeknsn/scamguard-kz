"""
ScamGuard KZ Telegram bot (aiogram 3).

    cp .env.example .env        # put your BOT_TOKEN from @BotFather there
    uvicorn app.main:app        # the bot calls this API
    python -m bot.bot

The bot forwards the message text to POST /predict and replies with the verdict.
It never logs or stores message text.
"""
from __future__ import annotations

import asyncio
import logging
import os

import httpx
from aiogram import Bot, Dispatcher, F
from aiogram.client.default import DefaultBotProperties
from aiogram.enums import ParseMode
from aiogram.filters import Command, CommandStart
from aiogram.types import Message
from dotenv import load_dotenv

from bot.texts import HELP, T, format_reply, pick_lang

load_dotenv()
BOT_TOKEN = os.getenv("BOT_TOKEN", "")
API_URL = os.getenv("API_URL", "http://localhost:8000").rstrip("/")
# Telegram text messages are <= 4096 chars and captions <= 1024, so this rarely triggers.
MAX_CHARS = int(os.getenv("BOT_MAX_CHARS", "4000"))

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(name)s: %(message)s")
log = logging.getLogger("scamguard.bot")

dp = Dispatcher()


async def call_api(text: str) -> dict:
    """POST the text to the backend and return its JSON answer."""
    async with httpx.AsyncClient(timeout=15) as client:
        response = await client.post(f"{API_URL}/predict", json={"text": text})
        response.raise_for_status()
        return response.json()


@dp.message(CommandStart())
@dp.message(Command("help"))
async def cmd_help(message: Message) -> None:
    await message.answer(HELP)


# Text messages and forwarded media WITH a caption (photo + text, etc.).
@dp.message(F.text | F.caption)
async def check_message(message: Message) -> None:
    user_lang = pick_lang(message.from_user.language_code if message.from_user else None)
    text = (message.text or message.caption or "").strip()
    if not text:
        await message.answer(T["empty"][user_lang])
        return

    truncated = len(text) > MAX_CHARS
    text = text[:MAX_CHARS]

    try:
        result = await call_api(text)
    except (httpx.HTTPError, ValueError) as exc:
        # Log only the error type — never the message itself.
        log.warning("API call failed: %s", type(exc).__name__)
        await message.answer(T["error"][user_lang])
        return

    # Reply in the language of the message; for mixed RU/KZ the API gives Russian reasons.
    lang = pick_lang(result.get("language"))
    reply = format_reply(result, lang)
    if truncated:
        reply = T["truncated"][lang].format(n=MAX_CHARS) + "\n\n" + reply
    await message.answer(reply)


# Anything else: stickers, voice, photos without caption, files...
@dp.message()
async def not_text(message: Message) -> None:
    user_lang = pick_lang(message.from_user.language_code if message.from_user else None)
    await message.answer(T["not_text"][user_lang])


async def main() -> None:
    if not BOT_TOKEN:
        raise SystemExit("BOT_TOKEN is not set. Copy .env.example to .env and add your token.")
    bot = Bot(BOT_TOKEN, default=DefaultBotProperties(parse_mode=ParseMode.HTML))
    log.info("Bot started, API = %s", API_URL)
    await dp.start_polling(bot)


if __name__ == "__main__":
    asyncio.run(main())
