"""
Cameras API Routes
"""

from fastapi import APIRouter, Depends, HTTPException, status
from typing import List
from app.models.schemas import Camera, CameraCreate, CameraTest
from app.models.db_models import create_camera, get_camera_by_id, get_cameras_by_college
from app.core.dependencies import get_database, get_current_user, require_role
from app.services.rtsp_utils import test_rtsp_stream, encrypt_rtsp_url
from motor.motor_asyncio import AsyncIOMotorDatabase

router = APIRouter()


@router.post("/cameras/", response_model=Camera)
async def create_camera_endpoint(
    camera_data: CameraCreate,
    current_user = Depends(require_role("admin", "superadmin")),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Create a new camera"""
    # Verify college access
    if current_user.role.value == "admin":
        if camera_data.college_id != current_user.college_id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Can only add cameras to your college"
            )
    
    # Encrypt RTSP URL
    encrypted_rtsp = encrypt_rtsp_url(camera_data.rtsp_url)
    
    # Create camera
    camera = await create_camera(db, camera_data, encrypted_rtsp)
    
    return camera


@router.get("/cameras/", response_model=List[Camera])
async def get_cameras(
    college_id: str = None,
    current_user = Depends(get_current_user),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Get cameras"""
    query_college_id = college_id
    
    if current_user.role.value == "superadmin":
        if not query_college_id:
            # Get all cameras (simplified)
            cameras = []
            cursor = db.cameras.find({})
            async for doc in cursor:
                from app.models.db_models import serialize_doc
                cameras.append(Camera(**serialize_doc(doc)))
            return cameras
    elif current_user.role.value == "admin":
        query_college_id = current_user.college_id
    else:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Access denied"
        )
    
    if not query_college_id:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="College ID required"
        )
    
    return await get_cameras_by_college(db, query_college_id)


@router.get("/cameras/{camera_id}", response_model=Camera)
async def get_camera(
    camera_id: str,
    current_user = Depends(get_current_user),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Get camera by ID"""
    camera = await get_camera_by_id(db, camera_id)
    if not camera:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Camera not found"
        )
    
    # Check permissions
    if current_user.role.value == "superadmin":
        return camera
    elif current_user.role.value == "admin":
        if camera.college_id == current_user.college_id:
            return camera
    
    raise HTTPException(
        status_code=status.HTTP_403_FORBIDDEN,
        detail="Access denied"
    )


@router.post("/cameras/{camera_id}/test", response_model=CameraTest)
async def test_camera(
    camera_id: str,
    current_user = Depends(require_role("admin", "superadmin")),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Test RTSP stream connection"""
    camera = await get_camera_by_id(db, camera_id)
    if not camera:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Camera not found"
        )
    
    # Check permissions
    if current_user.role.value == "admin":
        if camera.college_id != current_user.college_id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Access denied"
            )
    
    # Decrypt and test RTSP URL
    from app.services.rtsp_utils import decrypt_rtsp_url
    rtsp_url = decrypt_rtsp_url(camera.rtsp_url_encrypted)
    
    success, message, latency = await test_rtsp_stream(rtsp_url)
    
    if success:
        # Update last_seen
        from app.models.db_models import update_camera_last_seen
        await update_camera_last_seen(db, camera_id)
    
    return CameraTest(
        success=success,
        message=message,
        latency_ms=latency
    )


@router.delete("/cameras/{camera_id}")
async def delete_camera(
    camera_id: str,
    current_user = Depends(require_role("admin", "superadmin")),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Delete a camera"""
    camera = await get_camera_by_id(db, camera_id)
    if not camera:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Camera not found"
        )
    
    # Check permissions
    if current_user.role.value == "admin":
        if camera.college_id != current_user.college_id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Access denied"
            )
    
    from bson import ObjectId
    await db.cameras.delete_one({"_id": ObjectId(camera_id)})
    
    return {"message": "Camera deleted successfully"}

