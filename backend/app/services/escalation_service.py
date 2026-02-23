"""
Escalation Chain Service
Handles automatic escalation of high-severity incidents
"""

from typing import Optional, List
from datetime import datetime, timedelta
from motor.motor_asyncio import AsyncIOMotorDatabase
from app.models.schemas import Incident, Severity
from app.services.notification_service import NotificationService
from bson import ObjectId


class EscalationService:
    """Service for handling incident escalation"""
    
    def __init__(self):
        self.escalation_timeout_minutes = 15  # Escalate if not acknowledged in 15 minutes
        self.notification_service = NotificationService()
    
    async def check_and_escalate(
        self,
        db: AsyncIOMotorDatabase,
        incident_id: str
    ):
        """
        Check if incident needs escalation and escalate if needed
        """
        incident = await db.incidents.find_one({"_id": ObjectId(incident_id)})
        if not incident:
            return
        
        # Only escalate high/critical severity incidents
        severity = incident.get("severity")
        if severity not in ["high", "critical"]:
            return
        
        # Check if already acknowledged
        status = incident.get("status")
        if status in ["acknowledged", "investigating", "resolved", "closed"]:
            return
        
        # Check time since creation
        created_at = incident.get("created_at")
        if isinstance(created_at, str):
            created_at = datetime.fromisoformat(created_at.replace('Z', '+00:00'))
        
        time_diff = (datetime.utcnow() - created_at).total_seconds() / 60
        
        if time_diff >= self.escalation_timeout_minutes:
            await self._escalate_incident(db, incident)
    
    async def _escalate_incident(
        self,
        db: AsyncIOMotorDatabase,
        incident: dict
    ):
        """Escalate incident to next level"""
        incident_id = str(incident["_id"])
        college_id = incident.get("college_id")
        current_assigned = incident.get("assigned_to")
        
        # Get escalation chain
        escalation_chain = await self._get_escalation_chain(db, college_id)
        
        # Find next person in chain
        next_assignee = None
        if current_assigned:
            # Find current position in chain
            try:
                current_index = escalation_chain.index(current_assigned)
                if current_index + 1 < len(escalation_chain):
                    next_assignee = escalation_chain[current_index + 1]
            except ValueError:
                # Current assignee not in chain, use first
                next_assignee = escalation_chain[0] if escalation_chain else None
        else:
            # No assignee, use first in chain
            next_assignee = escalation_chain[0] if escalation_chain else None
        
        # Update incident
        update_data = {
            "assigned_to": next_assignee,
            "status": "reported",  # Reset to reported for new assignee
            "updated_at": datetime.utcnow()
        }
        
        # Add timeline event
        timeline_event = {
            "event_type": "escalated",
            "description": f"Incident escalated to {next_assignee or 'next level'}",
            "user_id": "system",
            "user_name": "System",
            "timestamp": datetime.utcnow(),
            "metadata": {
                "previous_assignee": current_assigned,
                "new_assignee": next_assignee,
                "escalation_reason": "Timeout - not acknowledged within 15 minutes"
            }
        }
        
        await db.incidents.update_one(
            {"_id": ObjectId(incident_id)},
            {
                "$set": update_data,
                "$push": {"timeline_events": timeline_event}
            }
        )
        
        # Send notifications
        await self.notification_service.send_escalation_notification(
            incident_id,
            next_assignee,
            college_id
        )
    
    async def _get_escalation_chain(
        self,
        db: AsyncIOMotorDatabase,
        college_id: str
    ) -> List[str]:
        """
        Get escalation chain for a college
        Default: Warden -> Admin -> SuperAdmin
        """
        chain = []
        
        # Get wardens
        warden_cursor = db.users.find({
            "college_id": college_id,
            "role": "warden",
            "status": "active"
        }).limit(5)
        
        async for warden in warden_cursor:
            chain.append(str(warden["_id"]))
        
        # Get admin
        admin = await db.users.find_one({
            "college_id": college_id,
            "role": "admin",
            "status": "active"
        })
        if admin:
            chain.append(str(admin["_id"]))
        
        # Get superadmin (global)
        superadmin = await db.users.find_one({
            "role": "superadmin",
            "status": "active"
        })
        if superadmin:
            chain.append(str(superadmin["_id"]))
        
        return chain
    
    async def setup_escalation_monitor(
        self,
        db: AsyncIOMotorDatabase
    ):
        """
        Background task to monitor and escalate incidents
        Should be called periodically (e.g., every 5 minutes)
        """
        # Find high/critical incidents that are not acknowledged
        cursor = db.incidents.find({
            "severity": {"$in": ["high", "critical"]},
            "status": "reported",
            "created_at": {
                "$lte": datetime.utcnow() - timedelta(minutes=self.escalation_timeout_minutes)
            }
        })
        
        async for incident in cursor:
            await self.check_and_escalate(db, str(incident["_id"]))

