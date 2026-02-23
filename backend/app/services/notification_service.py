"""
Notification Service - FCM, Telegram, WhatsApp
"""

from typing import List, Dict, Any, Optional
from app.core.config import settings
from app.models.schemas import Incident, User
import asyncio

# FCM
try:
    from pyfcm import FCMNotification
    FCM_AVAILABLE = True
except ImportError:
    FCM_AVAILABLE = False
    print("Warning: pyfcm not installed. FCM notifications disabled.")


class NotificationService:
    """Unified notification service"""
    
    def __init__(self):
        self.fcm_client = None
        if FCM_AVAILABLE and settings.FIREBASE_SERVER_KEY:
            try:
                self.fcm_client = FCMNotification(api_key=settings.FIREBASE_SERVER_KEY)
            except Exception as e:
                print(f"Warning: FCM initialization failed: {e}")
    
    async def send_fcm_notification(
        self,
        registration_ids: List[str],
        title: str,
        body: str,
        data: Optional[Dict[str, Any]] = None
    ) -> bool:
        """Send FCM push notification"""
        if not self.fcm_client or not settings.ENABLE_FCM:
            return False
        
        try:
            result = self.fcm_client.notify_multiple_devices(
                registration_ids=registration_ids,
                message_title=title,
                message_body=body,
                data_message=data
            )
            return result.get("success", 0) > 0
        except Exception as e:
            print(f"FCM notification error: {e}")
            return False
    
    async def send_telegram_message(
        self,
        message: str,
        chat_id: Optional[str] = None
    ) -> bool:
        """Send Telegram message"""
        if not settings.ENABLE_TELEGRAM or not settings.TELEGRAM_BOT_TOKEN:
            return False
        
        try:
            from app.services.telegram_service import TelegramService
            telegram_service = TelegramService()
            target_chat = chat_id or settings.TELEGRAM_CHAT_ID
            return await telegram_service.send_message(target_chat, message)
        except Exception as e:
            print(f"Telegram notification error: {e}")
            return False
    
    async def send_incident_notification(self, incident: Incident):
        """Send notification for new incident"""
        title = f"New {incident.category.value} Incident"
        body = incident.description[:100] + "..." if len(incident.description) > 100 else incident.description
        
        # Get recipients based on role
        from app.core.dependencies import get_database
        from app.models.db_models import get_users_by_college
        from app.models.schemas import UserRole
        
        db = await get_database()
        recipients = await get_users_by_college(db, incident.college_id, role=UserRole.WARDEN)
        recipients += await get_users_by_college(db, incident.college_id, role=UserRole.ADMIN)
        
        # Send FCM to all wardens and admins
        fcm_tokens = []  # TODO: Store FCM tokens in user model
        if fcm_tokens:
            await self.send_fcm_notification(
                fcm_tokens,
                title,
                body,
                {"incident_id": incident.id, "type": "incident"}
            )
        
        # Send Telegram alert
        telegram_msg = f"🚨 {title}\n\n{body}\n\nLocation: {incident.location.coordinates}\nSeverity: {incident.severity.value}"
        await self.send_telegram_message(telegram_msg)
    
    async def send_incident_acknowledgment(self, incident: Incident, user: User):
        """Send notification when incident is acknowledged"""
        title = f"Incident Acknowledged"
        body = f"{user.name} has acknowledged the incident"
        
        # Notify reporter if not anonymous
        if not incident.anonymous:
            # TODO: Send to reporter
            pass
    
    async def send_user_approval_notification(self, user: User):
        """Send notification when user is approved"""
        title = "Account Approved"
        body = f"Your account has been approved. You can now log in."
        
        # TODO: Send to user's FCM token
        pass
    
    async def send_escalation_notification(
        self,
        incident_id: str,
        assignee_id: Optional[str],
        college_id: str
    ):
        """Send notification when incident is escalated"""
        title = "🚨 Incident Escalated"
        body = f"High-priority incident {incident_id} has been escalated and requires your attention."
        
        # Send to assignee if specified
        if assignee_id:
            # TODO: Get FCM token for assignee and send
            pass
        
        # Also send to all admins in college
        from app.core.dependencies import get_database
        from app.models.db_models import get_users_by_college
        from app.models.schemas import UserRole
        
        db = await get_database()
        admins = await get_users_by_college(db, college_id, role=UserRole.ADMIN)
        
        # Send FCM
        # TODO: Get FCM tokens and send
        
        # Send Telegram
        await self.send_telegram_message(
            f"{title}\n\n{body}\n\nCollege ID: {college_id}"
        )
    
    async def send_broadcast_notification(
        self,
        title: str,
        message: str,
        recipient_ids: List[str],
        image_url: Optional[str] = None
    ):
        """Send broadcast notification to multiple recipients"""
        # TODO: Get FCM tokens for all recipients
        fcm_tokens = []  # Get from user model
        
        if fcm_tokens:
            await self.send_fcm_notification(
                fcm_tokens,
                title,
                message,
                {"type": "broadcast", "image_url": image_url}
            )

