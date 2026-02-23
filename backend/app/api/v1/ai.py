"""
AI/ML API Routes
"""

from fastapi import APIRouter, Depends, HTTPException, status
from app.models.schemas import AIInferenceRequest, AIInferenceResponse, User
from app.core.dependencies import get_current_user, require_role
import sys
import os

# Add ml directory to path
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "../../../ml"))
from inference import get_inference

router = APIRouter()


@router.post("/ai/infer", response_model=AIInferenceResponse)
async def infer_ai(
    request: AIInferenceRequest,
    current_user: User = Depends(require_role("admin", "superadmin", "warden"))
):
    """Run AI inference on image or video"""
    inference = get_inference()
    
    if request.image_bytes:
        # Decode base64 image
        import base64
        try:
            image_bytes = base64.b64decode(request.image_bytes)
            result = inference.infer_image(image_bytes)
            return AIInferenceResponse(**result)
        except Exception as e:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=f"Error processing image: {str(e)}"
            )
    
    elif request.video_path:
        if not os.path.exists(request.video_path):
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Video file not found"
            )
        result = inference.infer_video(request.video_path)
        return AIInferenceResponse(**result)
    
    else:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Either image_bytes or video_path must be provided"
        )


@router.post("/ai/process-rtsp")
async def process_rtsp_stream(
    camera_id: str,
    current_user: User = Depends(require_role("admin", "superadmin"))
):
    """Trigger RTSP stream processing for a camera"""
    from app.tasks.video_tasks import process_rtsp_stream
    
    # Queue the task
    task = process_rtsp_stream.delay(camera_id)
    
    return {
        "message": "RTSP processing queued",
        "task_id": task.id,
        "camera_id": camera_id
    }


@router.get("/ai/model-info")
async def get_model_info(
    current_user: User = Depends(require_role("admin", "superadmin"))
):
    """Get AI model information"""
    inference = get_inference()
    return inference.get_model_info()

