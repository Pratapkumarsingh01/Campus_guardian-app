"""
Safety Companion Mode API Routes
"""

from fastapi import APIRouter, Depends, HTTPException, status
from typing import List, Optional
from app.models.schemas import User
from app.core.dependencies import get_database, get_current_user, require_role
from motor.motor_asyncio import AsyncIOMotorDatabase
from pydantic import BaseModel
from datetime import datetime, timedelta
from bson import ObjectId

router = APIRouter()


class SafetyCompanionStart(BaseModel):
    student_id: str
    duration_minutes: Optional[int] = 60


class LocationUpdate(BaseModel):
    latitude: float
    longitude: float
    timestamp: datetime
    speed: Optional[float] = None
    accuracy: Optional[float] = None


@router.post("/safety-companion/start")
async def start_safety_companion(
    companion_data: SafetyCompanionStart,
    current_user: User = Depends(require_role("student")),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Start Safety Companion Mode"""
    if current_user.id != companion_data.student_id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Can only start companion mode for yourself"
        )
    
    # Check if already active
    existing = await db.safety_companions.find_one({
        "student_id": companion_data.student_id,
        "status": "active"
    })
    
    if existing:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Safety Companion Mode already active"
        )
    
    # Create companion session
    companion = {
        "student_id": companion_data.student_id,
        "college_id": current_user.college_id,
        "status": "active",
        "started_at": datetime.utcnow(),
        "duration_minutes": companion_data.duration_minutes or 60,
        "expected_end_at": datetime.utcnow() + timedelta(minutes=companion_data.duration_minutes or 60),
        "last_location": None,
        "last_update": datetime.utcnow(),
        "location_history": [],
        "alerts_sent": []
    }
    
    result = await db.safety_companions.insert_one(companion)
    
    # Notify admins/wardens
    from app.services.notification_service import NotificationService
    notification_service = NotificationService()
    # TODO: Send notification to admins/wardens
    
    return {
        "id": str(result.inserted_id),
        "status": "active",
        "started_at": companion["started_at"].isoformat(),
        "message": "Safety Companion Mode started"
    }


@router.post("/safety-companion/update-location")
async def update_location(
    location_data: LocationUpdate,
    current_user: User = Depends(require_role("student")),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Update location in Safety Companion Mode"""
    # Find active companion session
    companion = await db.safety_companions.find_one({
        "student_id": current_user.id,
        "status": "active"
    })
    
    if not companion:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="No active Safety Companion session"
        )
    
    # Update location
    location_entry = {
        "latitude": location_data.latitude,
        "longitude": location_data.longitude,
        "timestamp": location_data.timestamp,
        "speed": location_data.speed,
        "accuracy": location_data.accuracy
    }
    
    # Check for unusual patterns
    alerts = []
    if companion.get("last_location"):
        last_lat = companion["last_location"]["latitude"]
        last_lng = companion["last_location"]["longitude"]
        last_time = companion["last_location"]["timestamp"]
        
        # Check if stopped moving for more than 5 minutes
        time_diff = (location_data.timestamp - last_time).total_seconds() / 60
        if time_diff > 5 and location_data.speed == 0:
            alerts.append("student_stopped")
    
    # Update companion
    await db.safety_companions.update_one(
        {"_id": ObjectId(companion["_id"])},
        {
            "$set": {
                "last_location": location_entry,
                "last_update": datetime.utcnow()
            },
            "$push": {
                "location_history": {
                    "$each": [location_entry],
                    "$slice": -100  # Keep last 100 locations
                }
            }
        }
    )
    
    # Send alerts if needed
    if alerts:
        from app.services.notification_service import NotificationService
        notification_service = NotificationService()
        # TODO: Send panic escalation
    
    return {"message": "Location updated", "alerts": alerts}


@router.post("/safety-companion/end")
async def end_safety_companion(
    current_user: User = Depends(require_role("student")),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """End Safety Companion Mode"""
    companion = await db.safety_companions.find_one({
        "student_id": current_user.id,
        "status": "active"
    })
    
    if not companion:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="No active Safety Companion session"
        )
    
    await db.safety_companions.update_one(
        {"_id": ObjectId(companion["_id"])},
        {
            "$set": {
                "status": "ended",
                "ended_at": datetime.utcnow()
            }
        }
    )
    
    return {"message": "Safety Companion Mode ended"}


@router.get("/safety-companion/active")
async def get_active_companions(
    college_id: Optional[str] = None,
    current_user: User = Depends(require_role("admin", "warden", "superadmin")),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Get active Safety Companion sessions (Admin/Warden only)"""
    query = {"status": "active"}
    
    if current_user.role.value == "admin":
        query["college_id"] = current_user.college_id
    elif current_user.role.value == "warden":
        query["college_id"] = current_user.college_id
    elif current_user.role.value == "superadmin":
        if college_id:
            query["college_id"] = college_id
    
    cursor = db.safety_companions.find(query)
    companions = []
    async for doc in cursor:
        doc["id"] = str(doc["_id"])
        del doc["_id"]
        companions.append(doc)
    
    return companions

