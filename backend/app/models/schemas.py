"""
Pydantic Schemas for Request/Response Models
"""

from pydantic import BaseModel, EmailStr, Field
from typing import Optional, List, Dict, Any
from datetime import datetime
from enum import Enum


class UserRole(str, Enum):
    """User roles"""
    SUPERADMIN = "superadmin"
    ADMIN = "admin"
    WARDEN = "warden"
    STUDENT = "student"


class UserStatus(str, Enum):
    """User account status"""
    PENDING = "pending"
    ACTIVE = "active"
    SUSPENDED = "suspended"


class IncidentStatus(str, Enum):
    """Incident status"""
    REPORTED = "reported"
    ACKNOWLEDGED = "acknowledged"
    INVESTIGATING = "investigating"
    RESOLVED = "resolved"
    CLOSED = "closed"


class IncidentCategory(str, Enum):
    """Incident categories"""
    THEFT = "theft"
    ASSAULT = "assault"
    VANDALISM = "vandalism"
    TRESPASSING = "trespassing"
    SUSPICIOUS_ACTIVITY = "suspicious_activity"
    MEDICAL_EMERGENCY = "medical_emergency"
    FIRE = "fire"
    OTHER = "other"


class Severity(str, Enum):
    """Incident severity levels"""
    LOW = "low"
    MEDIUM = "medium"
    HIGH = "high"
    CRITICAL = "critical"


# Authentication Schemas
class LoginRequest(BaseModel):
    username: str
    password: str


class RegisterRequest(BaseModel):
    name: str
    username: str
    email: EmailStr
    phone: str
    password: str
    role: UserRole
    college_id: Optional[str] = None
    hostel: Optional[str] = None


class TokenResponse(BaseModel):
    access_token: str
    token_type: str = "bearer"
    user: "User"


# User Schemas
class User(BaseModel):
    id: str
    name: str
    username: str
    email: EmailStr
    phone: str
    role: UserRole
    college_id: Optional[str] = None
    hostel: Optional[str] = None
    status: UserStatus
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True


class UserCreate(BaseModel):
    name: str
    username: str
    email: EmailStr
    phone: str
    password: str
    role: UserRole
    college_id: Optional[str] = None
    hostel: Optional[str] = None


class UserUpdate(BaseModel):
    name: Optional[str] = None
    email: Optional[EmailStr] = None
    phone: Optional[str] = None
    hostel: Optional[str] = None
    status: Optional[UserStatus] = None


# College Schemas
class College(BaseModel):
    id: str
    name: str
    code: str
    contact_email: EmailStr
    status: str
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True


class CollegeCreate(BaseModel):
    name: str
    code: str
    contact_email: EmailStr


# Incident Schemas
class Location(BaseModel):
    type: str = "Point"
    coordinates: List[float]  # [longitude, latitude]


class MediaFile(BaseModel):
    url: str
    type: str  # image, video, audio
    thumbnail: Optional[str] = None


class AIResult(BaseModel):
    model_version: Optional[str] = None
    detections: List[Dict[str, Any]] = []
    confidence: Optional[float] = None
    processed_at: Optional[datetime] = None


class TimelineEvent(BaseModel):
    event_type: str
    description: str
    user_id: str
    user_name: str
    timestamp: datetime
    metadata: Optional[Dict[str, Any]] = None


class Incident(BaseModel):
    id: str
    reporter_id: str
    college_id: str
    location: Location
    category: IncidentCategory
    description: str
    media: List[MediaFile] = []
    ai_result: Optional[AIResult] = None
    severity: Severity
    status: IncidentStatus
    assigned_to: Optional[str] = None
    timeline_events: List[TimelineEvent] = []
    anonymous: bool = False
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True


class IncidentCreate(BaseModel):
    college_id: str
    location: Location
    category: IncidentCategory
    description: str
    media: List[MediaFile] = []
    anonymous: bool = False
    severity: Optional[Severity] = Severity.MEDIUM


class IncidentUpdate(BaseModel):
    status: Optional[IncidentStatus] = None
    assigned_to: Optional[str] = None
    severity: Optional[Severity] = None
    description: Optional[str] = None


class IncidentAcknowledge(BaseModel):
    notes: Optional[str] = None


# Camera Schemas
class Camera(BaseModel):
    id: str
    college_id: str
    name: str
    location: Location
    rtsp_url_encrypted: str
    enabled: bool
    last_seen: Optional[datetime] = None
    created_at: datetime
    updated_at: datetime

    class Config:
        from_attributes = True


class CameraCreate(BaseModel):
    college_id: str
    name: str
    location: Location
    rtsp_url: str


class CameraTest(BaseModel):
    success: bool
    message: str
    latency_ms: Optional[float] = None


# Heatmap Schemas
class HeatmapPoint(BaseModel):
    location: Location
    intensity: float
    timestamp: datetime


class HeatmapResponse(BaseModel):
    college_id: str
    range: str
    points: List[HeatmapPoint]
    generated_at: datetime


# AI Schemas
class AIInferenceRequest(BaseModel):
    image_bytes: Optional[str] = None  # base64 encoded
    video_path: Optional[str] = None
    incident_id: Optional[str] = None


class AIInferenceResponse(BaseModel):
    model_present: bool
    detections: List[Dict[str, Any]] = []
    count: int = 0
    timestamp: str
    placeholder: bool = False
    message: Optional[str] = None


# Notification Schemas
class NotificationCreate(BaseModel):
    type: str
    title: str
    body: str
    recipients: List[str]  # user IDs or role names
    data: Optional[Dict[str, Any]] = None


# Update forward references
TokenResponse.model_rebuild()
User.model_rebuild()

