"""
Incidents API Routes
"""

from fastapi import APIRouter, Depends, HTTPException, status, UploadFile, File
from typing import List, Optional
from app.models.schemas import (
    Incident, IncidentCreate, IncidentUpdate, IncidentAcknowledge,
    IncidentStatus, User
)
from app.models.db_models import (
    create_incident, get_incident_by_id, get_incidents_by_college,
    update_incident
)
from app.core.dependencies import get_database, get_current_user, require_role
from app.services.s3_service import S3Service
from app.services.notification_service import NotificationService
from app.services.pdf_service import PDFService
from fastapi.responses import Response
from motor.motor_asyncio import AsyncIOMotorDatabase

router = APIRouter()


@router.post("/incidents/", response_model=Incident)
async def create_incident_endpoint(
    incident_data: IncidentCreate,
    current_user: User = Depends(get_current_user),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Create a new incident"""
    # Verify college access
    if current_user.role.value not in ["superadmin", "admin", "warden", "student"]:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Invalid role"
        )
    
    # Students must be in the same college
    if current_user.role.value == "student":
        if current_user.college_id != incident_data.college_id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Can only report incidents in your college"
            )
    
    # Create incident
    incident = await create_incident(db, incident_data, current_user.id)
    
    # Upload media files to S3 (if any)
    if incident_data.media:
        s3_service = S3Service()
        for media in incident_data.media:
            # Media URLs should already be provided, but we can validate
            pass
    
    # Send notifications
    notification_service = NotificationService()
    await notification_service.send_incident_notification(incident)
    
    # Trigger AI inference if media is present
    if incident_data.media:
        from app.tasks.video_tasks import process_incident_media
        process_incident_media.delay(str(incident.id))
    
    return incident


@router.get("/incidents/", response_model=List[Incident])
async def get_incidents(
    college_id: Optional[str] = None,
    status: Optional[IncidentStatus] = None,
    limit: int = 100,
    current_user: User = Depends(get_current_user),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Get incidents (filtered by permissions)"""
    # Determine which college to query
    query_college_id = college_id
    
    if current_user.role.value == "superadmin":
        # SuperAdmin can see all or filter by college
        if not query_college_id:
            # Get all incidents (simplified - should add pagination)
            incidents = []
            cursor = db.incidents.find({}).sort("created_at", -1).limit(limit)
            async for doc in cursor:
                from app.models.db_models import serialize_doc
                incidents.append(Incident(**serialize_doc(doc)))
            return incidents
    elif current_user.role.value == "admin":
        # Admin sees incidents in their college
        query_college_id = current_user.college_id
    elif current_user.role.value == "warden":
        # Warden sees incidents in their college
        query_college_id = current_user.college_id
    elif current_user.role.value == "student":
        # Students see incidents in their college (public ones)
        query_college_id = current_user.college_id
    else:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Invalid role"
        )
    
    if not query_college_id:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="College ID required"
        )
    
    return await get_incidents_by_college(db, query_college_id, status, limit)


@router.get("/incidents/{incident_id}", response_model=Incident)
async def get_incident(
    incident_id: str,
    current_user: User = Depends(get_current_user),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Get incident by ID"""
    incident = await get_incident_by_id(db, incident_id)
    if not incident:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Incident not found"
        )
    
    # Check permissions
    if current_user.role.value == "superadmin":
        return incident
    elif current_user.role.value in ["admin", "warden"]:
        if incident.college_id == current_user.college_id:
            return incident
    elif current_user.role.value == "student":
        # Students can see their own reports or public incidents
        if incident.reporter_id == current_user.id or not incident.anonymous:
            return incident
    
    raise HTTPException(
        status_code=status.HTTP_403_FORBIDDEN,
        detail="Access denied"
    )


@router.post("/incidents/{incident_id}/acknowledge", response_model=Incident)
async def acknowledge_incident(
    incident_id: str,
    acknowledge_data: IncidentAcknowledge,
    current_user: User = Depends(require_role("warden", "admin")),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Acknowledge an incident"""
    incident = await get_incident_by_id(db, incident_id)
    if not incident:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Incident not found"
        )
    
    # Check college access
    if current_user.college_id != incident.college_id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Can only acknowledge incidents in your college"
        )
    
    # Update incident
    update_data = IncidentUpdate(
        status=IncidentStatus.ACKNOWLEDGED,
        assigned_to=current_user.id
    )
    
    updated_incident = await update_incident(
        db, incident_id, update_data,
        current_user.id, current_user.name, "acknowledged"
    )
    
    # Send notification
    notification_service = NotificationService()
    await notification_service.send_incident_acknowledgment(updated_incident, current_user)
    
    return updated_incident


@router.post("/incidents/{incident_id}/close", response_model=Incident)
async def close_incident(
    incident_id: str,
    current_user: User = Depends(require_role("warden", "admin")),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Close an incident"""
    incident = await get_incident_by_id(db, incident_id)
    if not incident:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Incident not found"
        )
    
    # Check college access
    if current_user.college_id != incident.college_id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Can only close incidents in your college"
        )
    
    # Update incident
    update_data = IncidentUpdate(status=IncidentStatus.CLOSED)
    updated_incident = await update_incident(
        db, incident_id, update_data,
        current_user.id, current_user.name, "closed"
    )
    
    return updated_incident


@router.post("/incidents/{incident_id}/upload-media")
async def upload_incident_media(
    incident_id: str,
    file: UploadFile = File(...),
    current_user: User = Depends(get_current_user),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Upload media to an incident"""
    incident = await get_incident_by_id(db, incident_id)
    if not incident:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Incident not found"
        )
    
    # Check permissions
    if current_user.id != incident.reporter_id and current_user.role.value not in ["warden", "admin"]:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Access denied"
        )
    
    # Upload to S3
    s3_service = S3Service()
    file_content = await file.read()
    media_url = await s3_service.upload_file(
        file_content,
        f"incidents/{incident_id}/{file.filename}",
        file.content_type
    )
    
    # Update incident with new media
    from bson import ObjectId
    await db.incidents.update_one(
        {"_id": ObjectId(incident_id)},
        {"$push": {"media": {"url": media_url, "type": file.content_type.split("/")[0]}}}
    )
    
    return {"url": media_url, "message": "Media uploaded successfully"}


@router.get("/incidents/{incident_id}/pdf")
async def get_incident_pdf(
    incident_id: str,
    current_user: User = Depends(get_current_user),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Generate and download PDF report for incident"""
    incident = await get_incident_by_id(db, incident_id)
    if not incident:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Incident not found"
        )
    
    # Check permissions
    if current_user.role.value not in ["admin", "warden", "superadmin"]:
        if current_user.id != incident.reporter_id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Access denied"
            )
    
    # Convert incident to dict for PDF service
    incident_dict = incident.dict()
    
    # Generate PDF
    pdf_service = PDFService()
    pdf_buffer = pdf_service.generate_incident_report(incident_dict)
    
    return Response(
        content=pdf_buffer.getvalue(),
        media_type="application/pdf",
        headers={
            "Content-Disposition": f"attachment; filename=incident_{incident_id}.pdf"
        }
    )

