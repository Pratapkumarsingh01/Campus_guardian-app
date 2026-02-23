"""
MongoDB Database Models and Operations
"""

from motor.motor_asyncio import AsyncIOMotorDatabase
from bson import ObjectId
from typing import Optional, List, Dict, Any
from datetime import datetime
from app.models.schemas import (
    User, UserCreate, UserUpdate, UserRole, UserStatus,
    College, CollegeCreate,
    Incident, IncidentCreate, IncidentUpdate, IncidentStatus,
    Camera, CameraCreate,
    Location, TimelineEvent
)
from app.core.security import get_password_hash


def serialize_doc(doc: Dict) -> Dict:
    """Convert MongoDB document to JSON-serializable format"""
    if doc is None:
        return None
    if "_id" in doc:
        doc["id"] = str(doc["_id"])
        del doc["_id"]
    # Convert ObjectId fields
    for key, value in doc.items():
        if isinstance(value, ObjectId):
            doc[key] = str(value)
        elif isinstance(value, datetime):
            doc[key] = value.isoformat()
    return doc


# User Operations
async def create_user(db: AsyncIOMotorDatabase, user_data: UserCreate) -> User:
    """Create a new user"""
    user_dict = user_data.dict()
    user_dict["password"] = get_password_hash(user_dict["password"])
    user_dict["status"] = UserStatus.PENDING
    user_dict["created_at"] = datetime.utcnow()
    user_dict["updated_at"] = datetime.utcnow()
    
    result = await db.users.insert_one(user_dict)
    user_dict["_id"] = result.inserted_id
    return User(**serialize_doc(user_dict))


async def get_user_by_id(db: AsyncIOMotorDatabase, user_id: str) -> Optional[User]:
    """Get user by ID"""
    if not ObjectId.is_valid(user_id):
        return None
    doc = await db.users.find_one({"_id": ObjectId(user_id)})
    if doc:
        return User(**serialize_doc(doc))
    return None


async def get_user_by_username(db: AsyncIOMotorDatabase, username: str) -> Optional[Dict]:
    """Get user by username (returns dict with password)"""
    doc = await db.users.find_one({"username": username})
    return serialize_doc(doc) if doc else None


async def get_users_by_college(
    db: AsyncIOMotorDatabase,
    college_id: str,
    role: Optional[UserRole] = None,
    status: Optional[UserStatus] = None
) -> List[User]:
    """Get users by college"""
    query = {"college_id": college_id}
    if role:
        query["role"] = role.value
    if status:
        query["status"] = status.value
    
    cursor = db.users.find(query)
    users = []
    async for doc in cursor:
        users.append(User(**serialize_doc(doc)))
    return users


async def update_user(
    db: AsyncIOMotorDatabase,
    user_id: str,
    user_update: UserUpdate
) -> Optional[User]:
    """Update user"""
    if not ObjectId.is_valid(user_id):
        return None
    
    update_data = user_update.dict(exclude_unset=True)
    update_data["updated_at"] = datetime.utcnow()
    
    result = await db.users.find_one_and_update(
        {"_id": ObjectId(user_id)},
        {"$set": update_data},
        return_document=True
    )
    
    if result:
        return User(**serialize_doc(result))
    return None


async def approve_user(db: AsyncIOMotorDatabase, user_id: str) -> Optional[User]:
    """Approve a pending user"""
    return await update_user(db, user_id, UserUpdate(status=UserStatus.ACTIVE))


# College Operations
async def create_college(db: AsyncIOMotorDatabase, college_data: CollegeCreate) -> College:
    """Create a new college"""
    college_dict = college_data.dict()
    college_dict["status"] = "active"
    college_dict["created_at"] = datetime.utcnow()
    college_dict["updated_at"] = datetime.utcnow()
    
    result = await db.colleges.insert_one(college_dict)
    college_dict["_id"] = result.inserted_id
    return College(**serialize_doc(college_dict))


async def get_college_by_id(db: AsyncIOMotorDatabase, college_id: str) -> Optional[College]:
    """Get college by ID"""
    if not ObjectId.is_valid(college_id):
        return None
    doc = await db.colleges.find_one({"_id": ObjectId(college_id)})
    if doc:
        return College(**serialize_doc(doc))
    return None


async def get_all_colleges(db: AsyncIOMotorDatabase) -> List[College]:
    """Get all colleges"""
    cursor = db.colleges.find({})
    colleges = []
    async for doc in cursor:
        colleges.append(College(**serialize_doc(doc)))
    return colleges


# Incident Operations
async def create_incident(
    db: AsyncIOMotorDatabase,
    incident_data: IncidentCreate,
    reporter_id: str
) -> Incident:
    """Create a new incident"""
    incident_dict = incident_data.dict()
    incident_dict["reporter_id"] = reporter_id
    incident_dict["status"] = IncidentStatus.REPORTED.value
    incident_dict["timeline_events"] = [{
        "event_type": "reported",
        "description": "Incident reported",
        "user_id": reporter_id,
        "user_name": "Reporter",
        "timestamp": datetime.utcnow(),
        "metadata": {}
    }]
    incident_dict["created_at"] = datetime.utcnow()
    incident_dict["updated_at"] = datetime.utcnow()
    
    result = await db.incidents.insert_one(incident_dict)
    incident_dict["_id"] = result.inserted_id
    return Incident(**serialize_doc(incident_dict))


async def get_incident_by_id(db: AsyncIOMotorDatabase, incident_id: str) -> Optional[Incident]:
    """Get incident by ID"""
    if not ObjectId.is_valid(incident_id):
        return None
    doc = await db.incidents.find_one({"_id": ObjectId(incident_id)})
    if doc:
        return Incident(**serialize_doc(doc))
    return None


async def get_incidents_by_college(
    db: AsyncIOMotorDatabase,
    college_id: str,
    status: Optional[IncidentStatus] = None,
    limit: int = 100
) -> List[Incident]:
    """Get incidents by college"""
    query = {"college_id": college_id}
    if status:
        query["status"] = status.value
    
    cursor = db.incidents.find(query).sort("created_at", -1).limit(limit)
    incidents = []
    async for doc in cursor:
        incidents.append(Incident(**serialize_doc(doc)))
    return incidents


async def update_incident(
    db: AsyncIOMotorDatabase,
    incident_id: str,
    incident_update: IncidentUpdate,
    user_id: str,
    user_name: str,
    event_type: str = "updated"
) -> Optional[Incident]:
    """Update incident and add timeline event"""
    if not ObjectId.is_valid(incident_id):
        return None
    
    update_data = incident_update.dict(exclude_unset=True)
    update_data["updated_at"] = datetime.utcnow()
    
    # Add timeline event
    timeline_event = {
        "event_type": event_type,
        "description": f"Incident {event_type}",
        "user_id": user_id,
        "user_name": user_name,
        "timestamp": datetime.utcnow(),
        "metadata": update_data
    }
    
    result = await db.incidents.find_one_and_update(
        {"_id": ObjectId(incident_id)},
        {
            "$set": update_data,
            "$push": {"timeline_events": timeline_event}
        },
        return_document=True
    )
    
    if result:
        return Incident(**serialize_doc(result))
    return None


# Camera Operations
async def create_camera(
    db: AsyncIOMotorDatabase,
    camera_data: CameraCreate,
    encrypted_rtsp: str
) -> Camera:
    """Create a new camera"""
    camera_dict = camera_data.dict()
    camera_dict["rtsp_url_encrypted"] = encrypted_rtsp
    camera_dict["enabled"] = True
    camera_dict["created_at"] = datetime.utcnow()
    camera_dict["updated_at"] = datetime.utcnow()
    
    result = await db.cameras.insert_one(camera_dict)
    camera_dict["_id"] = result.inserted_id
    return Camera(**serialize_doc(camera_dict))


async def get_camera_by_id(db: AsyncIOMotorDatabase, camera_id: str) -> Optional[Camera]:
    """Get camera by ID"""
    if not ObjectId.is_valid(camera_id):
        return None
    doc = await db.cameras.find_one({"_id": ObjectId(camera_id)})
    if doc:
        return Camera(**serialize_doc(doc))
    return None


async def get_cameras_by_college(db: AsyncIOMotorDatabase, college_id: str) -> List[Camera]:
    """Get cameras by college"""
    cursor = db.cameras.find({"college_id": college_id})
    cameras = []
    async for doc in cursor:
        cameras.append(Camera(**serialize_doc(doc)))
    return cameras


async def update_camera_last_seen(db: AsyncIOMotorDatabase, camera_id: str):
    """Update camera last seen timestamp"""
    if ObjectId.is_valid(camera_id):
        await db.cameras.update_one(
            {"_id": ObjectId(camera_id)},
            {"$set": {"last_seen": datetime.utcnow()}}
        )

