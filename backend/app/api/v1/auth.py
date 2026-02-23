"""
Authentication API Routes
"""

from fastapi import APIRouter, Depends, HTTPException, status
from app.models.schemas import LoginRequest, RegisterRequest, TokenResponse, User
from app.models.db_models import create_user, get_user_by_username, get_user_by_id
from app.core.security import verify_password, create_access_token, create_refresh_token, decode_access_token
from app.core.dependencies import get_database, get_current_user
from motor.motor_asyncio import AsyncIOMotorDatabase

router = APIRouter()


@router.post("/auth/login")
async def login(login_data: LoginRequest, db: AsyncIOMotorDatabase = Depends(get_database)):
    """User login"""
    user_dict = await get_user_by_username(db, login_data.username)
    
    if not user_dict:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Incorrect username or password"
        )
    
    if not verify_password(login_data.password, user_dict.get("password")):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Incorrect username or password"
        )
    
    if user_dict.get("status") != "active":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Account is pending approval or suspended"
        )
    
    # Create access token and refresh token
    access_token = create_access_token(data={"sub": str(user_dict["id"])})
    refresh_token = create_refresh_token(data={"sub": str(user_dict["id"])})
    
    # Get full user object
    user = await get_user_by_id(db, user_dict["id"])
    
    # Store refresh token in database (optional)
    from bson import ObjectId
    await db.users.update_one(
        {"_id": ObjectId(user_dict["id"])},
        {"$set": {"refresh_token": refresh_token}}
    )
    
    return {
        "access_token": access_token,
        "refresh_token": refresh_token,
        "token_type": "bearer",
        "user": user.dict()
    }


@router.post("/auth/refresh")
async def refresh_token(refresh_token: str, db: AsyncIOMotorDatabase = Depends(get_database)):
    """Refresh access token using refresh token"""
    payload = decode_access_token(refresh_token)
    
    if not payload or payload.get("type") != "refresh":
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid refresh token"
        )
    
    user_id = payload.get("sub")
    if not user_id:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid refresh token"
        )
    
    # Verify refresh token is still valid in database
    user = await get_user_by_id(db, user_id)
    if not user:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="User not found"
        )
    
    # Create new access token
    new_access_token = create_access_token(data={"sub": user_id})
    
    return {
        "access_token": new_access_token,
        "token_type": "bearer"
    }


@router.post("/auth/register", response_model=User)
async def register(register_data: RegisterRequest, db: AsyncIOMotorDatabase = Depends(get_database)):
    """User registration"""
    # Check if username already exists
    existing_user = await get_user_by_username(db, register_data.username)
    if existing_user:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Username already exists"
        )
    
    # Create user
    user = await create_user(db, register_data)
    
    return user


@router.get("/auth/me", response_model=User)
async def get_current_user_info(current_user: User = Depends(get_current_user)):
    """Get current user information"""
    return current_user
