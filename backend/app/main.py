"""
CampusGuardianX - FastAPI Main Application
"""

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from contextlib import asynccontextmanager
import os
from dotenv import load_dotenv

from app.core.config import settings
from app.api.v1 import auth, users, incidents, cameras, ai, heatmap, patrols, safety_companion, broadcasts
from app.core.dependencies import get_database

load_dotenv()


@asynccontextmanager
async def lifespan(app: FastAPI):
    """Application lifespan events"""
    # Startup
    print("🚀 CampusGuardianX Backend Starting...")
    db = await get_database()
    try:
        # Test database connection
        await db.client.admin.command('ping')
        print("✅ MongoDB connected successfully")
    except Exception as e:
        print(f"⚠️  MongoDB connection warning: {e}")
    
    yield
    
    # Shutdown
    print("🛑 CampusGuardianX Backend Shutting down...")


app = FastAPI(
    title=settings.APP_NAME,
    version=settings.APP_VERSION,
    description="CampusGuardianX - AI-Powered Campus Safety Platform",
    lifespan=lifespan
)

# CORS Middleware
app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.CORS_ORIGINS,
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# Health Check
@app.get("/health")
async def health_check():
    """Health check endpoint"""
    return {
        "status": "healthy",
        "service": settings.APP_NAME,
        "version": settings.APP_VERSION
    }


# Include routers
app.include_router(auth.router, prefix=settings.API_V1_PREFIX, tags=["Authentication"])
app.include_router(users.router, prefix=settings.API_V1_PREFIX, tags=["Users"])
app.include_router(incidents.router, prefix=settings.API_V1_PREFIX, tags=["Incidents"])
app.include_router(cameras.router, prefix=settings.API_V1_PREFIX, tags=["Cameras"])
app.include_router(ai.router, prefix=settings.API_V1_PREFIX, tags=["AI"])
app.include_router(heatmap.router, prefix=settings.API_V1_PREFIX, tags=["Heatmap"])
app.include_router(patrols.router, prefix=settings.API_V1_PREFIX, tags=["Patrols"])
app.include_router(safety_companion.router, prefix=settings.API_V1_PREFIX, tags=["Safety Companion"])
app.include_router(broadcasts.router, prefix=settings.API_V1_PREFIX, tags=["Broadcasts"])


# Global exception handler
@app.exception_handler(Exception)
async def global_exception_handler(request, exc):
    """Global exception handler"""
    return JSONResponse(
        status_code=500,
        content={"detail": "Internal server error", "message": str(exc)}
    )


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)

