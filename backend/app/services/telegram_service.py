"""
Telegram Bot Service
"""

from app.core.config import settings
import aiohttp
from typing import Optional


class TelegramService:
    """Telegram bot service for sending alerts"""
    
    def __init__(self):
        self.bot_token = settings.TELEGRAM_BOT_TOKEN
        self.base_url = f"https://api.telegram.org/bot{self.bot_token}"
    
    async def send_message(
        self,
        chat_id: str,
        message: str,
        parse_mode: str = "HTML"
    ) -> bool:
        """Send a message via Telegram bot"""
        if not self.bot_token:
            print("Telegram bot token not configured")
            return False
        
        url = f"{self.base_url}/sendMessage"
        payload = {
            "chat_id": chat_id,
            "text": message,
            "parse_mode": parse_mode
        }
        
        try:
            async with aiohttp.ClientSession() as session:
                async with session.post(url, json=payload) as response:
                    if response.status == 200:
                        return True
                    else:
                        error_text = await response.text()
                        print(f"Telegram API error: {error_text}")
                        return False
        except Exception as e:
            print(f"Telegram send error: {e}")
            return False
    
    async def send_alert(
        self,
        chat_id: str,
        title: str,
        message: str,
        incident_id: Optional[str] = None
    ) -> bool:
        """Send formatted alert message"""
        formatted_message = f"🚨 <b>{title}</b>\n\n{message}"
        if incident_id:
            formatted_message += f"\n\nIncident ID: {incident_id}"
        
        return await self.send_message(chat_id, formatted_message)

