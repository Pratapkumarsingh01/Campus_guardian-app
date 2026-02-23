"""
Broadcast System API Routes
"""

from fastapi import APIRouter, Depends, HTTPException, status, UploadFile, File
from typing import List, Optional
from app.models.schemas import User
from app.core.dependencies import get_database, get_current_user, require_role
from motor.motor_asyncio import AsyncIOMotorDatabase
from pydantic import BaseModel
from datetime import datetime
from bson import ObjectId

router = APIRouter()


class BroadcastCreate(BaseModel):
    title: str
    message: str
    recipients: List[str]  # user IDs or role names
    college_id: str
    image_url: Optional[str] = None
    priority: str = "normal"  # normal, high, urgent


@router.post("/broadcasts/")
async def create_broadcast(
    broadcast_data: BroadcastCreate,
    current_user: User = Depends(require_role("admin", "superadmin")),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Create a broadcast alert"""
    # Verify college access
    if current_user.role.value == "admin":
        if broadcast_data.college_id != current_user.college_id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Can only broadcast to your college"
            )
    
    # Create broadcast
    broadcast = {
        **broadcast_data.dict(),
        "created_by": current_user.id,
        "created_at": datetime.utcnow(),
        "status": "sent"
    }
    
    result = await db.broadcasts.insert_one(broadcast)
    
    # Send notifications
    from app.services.notification_service import NotificationService
    notification_service = NotificationService()
    
    # Get recipients
    recipients_list = []
    for recipient in broadcast_data.recipients:
        if recipient in ["student", "warden", "admin"]:
            # Get users by role
            cursor = db.users.find({
                "role": recipient,
                "college_id": broadcast_data.college_id,
                "status": "active"
            })
            async for user in cursor:
                recipients_list.append(str(user["_id"]))
        else:
            # Direct user ID
            recipients_list.append(recipient)
    
    # Send FCM notifications
    # TODO: Get FCM tokens and send
    await notification_service.send_broadcast_notification(
        broadcast_data.title,
        broadcast_data.message,
        recipients_list,
        broadcast_data.image_url
    )
    
    return {
        "id": str(result.inserted_id),
        "message": "Broadcast sent successfully",
        "recipients_count": len(recipients_list)
    }


@router.get("/broadcasts/")
async def get_broadcasts(
    college_id: Optional[str] = None,
    limit: int = 50,
    current_user: User = Depends(get_current_user),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Get broadcasts"""
    query = {}
    
    if current_user.role.value == "student":
        query["college_id"] = current_user.college_id
        query["$or"] = [
            {"recipients": {"$in": ["student", current_user.id]}},
            {"recipients": {"$size": 0}}  # Broadcast to all
        ]
    elif current_user.role.value == "warden":
        query["college_id"] = current_user.college_id
        query["$or"] = [
            {"recipients": {"$in": ["warden", current_user.id]}},
            {"recipients": {"$size": 0}}
        ]
    elif current_user.role.value == "admin":
        query["college_id"] = current_user.college_id
    elif current_user.role.value == "superadmin":
        if college_id:
            query["college_id"] = college_id
    
    cursor = db.broadcasts.find(query).sort("created_at", -1).limit(limit)
    broadcasts = []
    async for doc in cursor:
        doc["id"] = str(doc["_id"])
        del doc["_id"]
        broadcasts.append(doc)
    
    return broadcasts


@router.post("/broadcasts/{broadcast_id}/upload-image")
async def upload_broadcast_image(
    broadcast_id: str,
    file: UploadFile = File(...),
    current_user: User = Depends(require_role("admin", "superadmin")),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Upload image for broadcast"""
    broadcast = await db.broadcasts.find_one({"_id": ObjectId(broadcast_id)})
    if not broadcast:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Broadcast not found"
        )
    
    # Upload to S3
    from app.services.s3_service import S3Service
    s3_service = S3Service()
    file_content = await file.read()
    image_url = await s3_service.upload_file(
        file_content,
        f"broadcasts/{broadcast_id}/{file.filename}",
        file.content_type
    )
    
    # Update broadcast
    await db.broadcasts.update_one(
        {"_id": ObjectId(broadcast_id)},
        {"$set": {"image_url": image_url}}
    )
    
    return {"image_url": image_url}

