"""
Users API Routes
"""

from fastapi import APIRouter, Depends, HTTPException, status
from typing import List
from app.models.schemas import User, UserUpdate, UserRole, UserStatus
from app.models.db_models import (
    get_users_by_college, update_user, approve_user,
    get_user_by_id, get_all_colleges
)
from app.core.dependencies import get_database, get_current_user, require_role
from motor.motor_asyncio import AsyncIOMotorDatabase

router = APIRouter()


@router.get("/users/", response_model=List[User])
async def get_users(
    college_id: str = None,
    role: UserRole = None,
    status: UserStatus = None,
    current_user: User = Depends(get_current_user),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Get users (filtered by role and permissions)"""
    # SuperAdmin can see all users
    if current_user.role == UserRole.SUPERADMIN:
        # TODO: Implement pagination
        users = []
        if college_id:
            users = await get_users_by_college(db, college_id, role, status)
        else:
            # Get all users (simplified - should add pagination)
            from motor.motor_asyncio import AsyncIOMotorCursor
            cursor = db.users.find({})
            async for doc in cursor:
                from app.models.db_models import serialize_doc
                users.append(User(**serialize_doc(doc)))
        return users
    
    # Admin can see users in their college
    elif current_user.role == UserRole.ADMIN:
        if not current_user.college_id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="College not assigned"
            )
        return await get_users_by_college(db, current_user.college_id, role, status)
    
    # Others can only see themselves
    else:
        return [current_user]


@router.get("/users/{user_id}", response_model=User)
async def get_user(
    user_id: str,
    current_user: User = Depends(get_current_user),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Get user by ID"""
    # Users can see themselves, admins can see users in their college
    if user_id == current_user.id:
        return current_user
    
    user = await get_user_by_id(db, user_id)
    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="User not found"
        )
    
    # Check permissions
    if current_user.role == UserRole.SUPERADMIN:
        return user
    elif current_user.role == UserRole.ADMIN and user.college_id == current_user.college_id:
        return user
    else:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Access denied"
        )


@router.post("/users/{user_id}/approve", response_model=User)
async def approve_user_endpoint(
    user_id: str,
    current_user: User = Depends(require_role(UserRole.SUPERADMIN, UserRole.ADMIN)),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Approve a pending user"""
    user = await get_user_by_id(db, user_id)
    if not user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="User not found"
        )
    
    # Admin can only approve users in their college
    if current_user.role == UserRole.ADMIN:
        if user.college_id != current_user.college_id:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Can only approve users in your college"
            )
    
    approved_user = await approve_user(db, user_id)
    if not approved_user:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Failed to approve user"
        )
    
    # Send notification (TODO: implement)
    from app.services.notification_service import NotificationService
    notification_service = NotificationService()
    await notification_service.send_user_approval_notification(approved_user)
    
    return approved_user


@router.put("/users/{user_id}", response_model=User)
async def update_user_endpoint(
    user_id: str,
    user_update: UserUpdate,
    current_user: User = Depends(get_current_user),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Update user"""
    # Users can update themselves, admins can update users in their college
    if user_id != current_user.id:
        if current_user.role not in [UserRole.SUPERADMIN, UserRole.ADMIN]:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Can only update your own profile"
            )
        
        target_user = await get_user_by_id(db, user_id)
        if not target_user:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="User not found"
            )
        
        if current_user.role == UserRole.ADMIN:
            if target_user.college_id != current_user.college_id:
                raise HTTPException(
                    status_code=status.HTTP_403_FORBIDDEN,
                    detail="Can only update users in your college"
                )
    
    updated_user = await update_user(db, user_id, user_update)
    if not updated_user:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="User not found"
        )
    
    return updated_user


@router.get("/colleges/", response_model=List)
async def get_colleges(
    current_user: User = Depends(require_role(UserRole.SUPERADMIN)),
    db: AsyncIOMotorDatabase = Depends(get_database)
):
    """Get all colleges (SuperAdmin only)"""
    return await get_all_colleges(db)

