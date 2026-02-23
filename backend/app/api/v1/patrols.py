"""
Patrol System API Routes
"""

from fastapi import APIRouter, Depends, HTTPException, status
from typing import List, Optional
from app.models.schemas import User
from app.core.dependencies import get_database, get_current_user, require_role
from motor.motor_asyncio import AsyncIOMotorDatabase
from pydantic import BaseModel
from datetime import datetime
from bson import ObjectId

router = APIRouter()


class PatrolCheckpointCreate(BaseModel):
    college_id: str
    name: str
    location: dict  # GeoJSON
    qr_code: str
    description: Optional[str] = None


class PatrolLogCreate(BaseModel):
    checkpoint_id: str
    warden_id: str
    scanned_at: datetime
    notes: Optional[str] = None


@router.post("/patrols/checkpoints")
async def create_checkpoint(
    checkpoint_data: PatrolCheckpointCreate,
    current_user: User = Depends(require_role("admin", "superadmin")),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Create a patrol checkpoint (Admin only)"""
    if current_user.role.value == "admin":
        if checkpoint_data.college_id != current_user.college_id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Can only create checkpoints for your college"
            )
    
    checkpoint = {
        **checkpoint_data.dict(),
        "created_at": datetime.utcnow(),
        "updated_at": datetime.utcnow(),
        "enabled": True
    }
    
    result = await db.patrol_checkpoints.insert_one(checkpoint)
    checkpoint["_id"] = result.inserted_id
    
    return {"id": str(result.inserted_id), "message": "Checkpoint created successfully"}


@router.get("/patrols/checkpoints")
async def get_checkpoints(
    college_id: str,
    current_user: User = Depends(get_current_user),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Get patrol checkpoints for a college"""
    if current_user.role.value == "admin":
        if college_id != current_user.college_id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Access denied"
            )
    
    cursor = db.patrol_checkpoints.find({"college_id": college_id, "enabled": True})
    checkpoints = []
    async for doc in cursor:
        doc["id"] = str(doc["_id"])
        del doc["_id"]
        checkpoints.append(doc)
    
    return checkpoints


@router.post("/patrols/scan")
async def scan_checkpoint(
    qr_code: str,
    current_user: User = Depends(require_role("warden")),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Scan a checkpoint QR code"""
    # Find checkpoint by QR code
    checkpoint = await db.patrol_checkpoints.find_one({"qr_code": qr_code, "enabled": True})
    
    if not checkpoint:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Checkpoint not found"
        )
    
    # Verify college access
    if current_user.college_id != checkpoint.get("college_id"):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Checkpoint belongs to different college"
        )
    
    # Create patrol log
    patrol_log = {
        "checkpoint_id": str(checkpoint["_id"]),
        "warden_id": current_user.id,
        "scanned_at": datetime.utcnow(),
        "college_id": current_user.college_id,
        "created_at": datetime.utcnow()
    }
    
    result = await db.patrol_logs.insert_one(patrol_log)
    
    return {
        "id": str(result.inserted_id),
        "checkpoint_name": checkpoint.get("name"),
        "scanned_at": patrol_log["scanned_at"].isoformat(),
        "message": "Checkpoint scanned successfully"
    }


@router.get("/patrols/logs")
async def get_patrol_logs(
    warden_id: Optional[str] = None,
    college_id: Optional[str] = None,
    current_user: User = Depends(get_current_user),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Get patrol logs"""
    query = {}
    
    if current_user.role.value == "warden":
        query["warden_id"] = current_user.id
        query["college_id"] = current_user.college_id
    elif current_user.role.value == "admin":
        query["college_id"] = current_user.college_id
        if warden_id:
            query["warden_id"] = warden_id
    elif current_user.role.value == "superadmin":
        if college_id:
            query["college_id"] = college_id
        if warden_id:
            query["warden_id"] = warden_id
    
    cursor = db.patrol_logs.find(query).sort("scanned_at", -1).limit(100)
    logs = []
    async for doc in cursor:
        doc["id"] = str(doc["_id"])
        del doc["_id"]
        logs.append(doc)
    
    return logs


@router.get("/patrols/analytics")
async def get_patrol_analytics(
    warden_id: Optional[str] = None,
    days: int = 7,
    current_user: User = Depends(require_role("admin", "warden", "superadmin")),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Get patrol analytics (response time, frequency, coverage)"""
    from datetime import timedelta
    
    query = {}
    if current_user.role.value == "warden":
        query["warden_id"] = current_user.id
        query["college_id"] = current_user.college_id
    elif current_user.role.value == "admin":
        query["college_id"] = current_user.college_id
        if warden_id:
            query["warden_id"] = warden_id
    
    start_date = datetime.utcnow() - timedelta(days=days)
    query["scanned_at"] = {"$gte": start_date}
    
    # Get all checkpoints
    checkpoint_cursor = db.patrol_checkpoints.find({"college_id": query.get("college_id")})
    total_checkpoints = 0
    checkpoint_ids = []
    async for cp in checkpoint_cursor:
        total_checkpoints += 1
        checkpoint_ids.append(str(cp["_id"]))
    
    # Get patrol logs
    logs_cursor = db.patrol_logs.find(query)
    logs = []
    async for log in logs_cursor:
        logs.append(log)
    
    # Calculate metrics
    total_scans = len(logs)
    unique_checkpoints_scanned = len(set(log["checkpoint_id"] for log in logs))
    coverage = (unique_checkpoints_scanned / total_checkpoints * 100) if total_checkpoints > 0 else 0
    
    # Calculate average response time (time between scans)
    response_times = []
    logs_sorted = sorted(logs, key=lambda x: x["scanned_at"])
    for i in range(1, len(logs_sorted)):
        time_diff = (logs_sorted[i]["scanned_at"] - logs_sorted[i-1]["scanned_at"]).total_seconds() / 60
        response_times.append(time_diff)
    
    avg_response_time = sum(response_times) / len(response_times) if response_times else 0
    
    return {
        "total_scans": total_scans,
        "total_checkpoints": total_checkpoints,
        "unique_checkpoints_scanned": unique_checkpoints_scanned,
        "coverage_percentage": round(coverage, 2),
        "average_response_time_minutes": round(avg_response_time, 2),
        "scans_per_day": round(total_scans / days, 2) if days > 0 else 0,
        "period_days": days
    }

