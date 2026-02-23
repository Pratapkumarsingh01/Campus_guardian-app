"""
Heatmap API Routes
"""

from fastapi import APIRouter, Depends, HTTPException, status
from app.models.schemas import HeatmapResponse, User
from app.core.dependencies import get_database, get_current_user
from app.services.heatmap_service import HeatmapService
from motor.motor_asyncio import AsyncIOMotorDatabase
from datetime import datetime

router = APIRouter()


@router.get("/heatmap", response_model=HeatmapResponse)
async def get_heatmap(
    college_id: str,
    range: str = "24h",  # 1h, 24h, 7d, 30d
    current_user: User = Depends(get_current_user),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Get heatmap data for a college"""
    # Check permissions
    if current_user.role.value == "admin":
        if college_id != current_user.college_id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Can only view heatmap for your college"
            )
    elif current_user.role.value == "student":
        if college_id != current_user.college_id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Can only view heatmap for your college"
            )
    
    heatmap_service = HeatmapService()
    heatmap_data = await heatmap_service.compute_heatmap(db, college_id, range)
    
    return heatmap_data


@router.post("/heatmap/recompute")
async def recompute_heatmap(
    college_id: str,
    current_user: User = Depends(get_current_user),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Manually trigger heatmap recomputation"""
    # Only admins and superadmins can trigger recomputation
    if current_user.role.value not in ["admin", "superadmin"]:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Access denied"
        )
    
    heatmap_service = HeatmapService()
    await heatmap_service.recompute_heatmap(db, college_id)
    
    return {"message": "Heatmap recomputation queued"}


@router.get("/heatmap/predictive")
async def get_predictive_heatmap(
    college_id: str,
    current_user: User = Depends(get_current_user),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Get predictive heatmap based on last 7 days"""
    # Check permissions
    if current_user.role.value == "admin":
        if college_id != current_user.college_id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Can only view predictive heatmap for your college"
            )
    elif current_user.role.value == "student":
        if college_id != current_user.college_id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Can only view predictive heatmap for your college"
            )
    
    heatmap_service = HeatmapService()
    predictions = await heatmap_service.compute_predictive_heatmap(db, college_id)
    
    return {
        "college_id": college_id,
        "predictions": predictions,
        "generated_at": datetime.utcnow().isoformat()
    }

