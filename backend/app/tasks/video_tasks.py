"""
Celery Background Tasks for Video Processing
"""

from app.tasks.celery_worker import celery_app
from app.core.dependencies import get_database
from app.models.db_models import get_camera_by_id, get_incident_by_id
from app.services.s3_service import S3Service
import sys
import os

# Add ml directory to path
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "../../../ml"))
from inference import get_inference


@celery_app.task(name="process_rtsp_stream")
def process_rtsp_stream(camera_id: str):
    """
    Process RTSP stream from a camera
    Continuously monitors stream and processes frames
    """
    import asyncio
    from app.services.rtsp_utils import decrypt_rtsp_url
    import cv2
    import tempfile
    from datetime import datetime
    
    async def process():
        db = await get_database()
        camera = await get_camera_by_id(db, camera_id)
        
        if not camera:
            return {"error": "Camera not found"}
        
        # Decrypt RTSP URL
        from app.services.rtsp_utils import decrypt_rtsp_url
        rtsp_url = decrypt_rtsp_url(camera.rtsp_url_encrypted)
        
        if not rtsp_url:
            return {"error": "Failed to decrypt RTSP URL"}
        
        # Open stream
        cap = cv2.VideoCapture(rtsp_url)
        
        if not cap.isOpened():
            return {"error": "Failed to open RTSP stream"}
        
        # Process frames
        inference = get_inference()
        frame_count = 0
        detection_count = 0
        
        try:
            while True:
                ret, frame = cap.read()
                if not ret:
                    break
                
                frame_count += 1
                
                # Process every 30th frame (1 FPS if stream is 30 FPS)
                if frame_count % 30 == 0:
                    # Convert frame to bytes
                    _, buffer = cv2.imencode('.jpg', frame)
                    image_bytes = buffer.tobytes()
                    
                    # Run inference
                    result = inference.infer_image(image_bytes)
                    
                    if result.get("detections") and len(result["detections"]) > 0:
                        detection_count += len(result["detections"])
                        
                        # Create incident if critical detection
                        # TODO: Implement incident creation logic
                        print(f"Detection found: {result['detections']}")
        
        finally:
            cap.release()
        
        return {
            "camera_id": camera_id,
            "frames_processed": frame_count,
            "detections": detection_count
        }
    
    return asyncio.run(process())


@celery_app.task(name="process_incident_media")
def process_incident_media(incident_id: str):
    """
    Process media files from an incident
    Run AI inference on images/videos
    """
    import asyncio
    
    async def process():
        db = await get_database()
        incident = await get_incident_by_id(db, incident_id)
        
        if not incident:
            return {"error": "Incident not found"}
        
        inference = get_inference()
        all_detections = []
        
        # Process each media file
        for media in incident.media:
            if media.type == "image":
                # Download and process image
                s3_service = S3Service()
                # TODO: Download from S3 and process
                pass
            elif media.type == "video":
                # Process video
                # TODO: Download from S3 and process
                pass
        
        # Update incident with AI results
        from bson import ObjectId
        from datetime import datetime
        
        ai_result = {
            "model_version": "1.0",
            "detections": all_detections,
            "confidence": 0.0,
            "processed_at": datetime.utcnow()
        }
        
        await db.incidents.update_one(
            {"_id": ObjectId(incident_id)},
            {"$set": {"ai_result": ai_result}}
        )
        
        return {
            "incident_id": incident_id,
            "detections": len(all_detections)
        }
    
    return asyncio.run(process())

