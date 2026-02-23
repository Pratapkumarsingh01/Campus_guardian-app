"""
Heatmap Service - Compute and manage heatmap data
"""

from typing import List, Dict, Any
from datetime import datetime, timedelta
from app.core.config import settings
from app.models.schemas import HeatmapResponse, HeatmapPoint, Location
from motor.motor_asyncio import AsyncIOMotorDatabase
from bson import ObjectId


class HeatmapService:
    """Heatmap computation service"""
    
    def __init__(self):
        self.decay_factor = settings.HEATMAP_DECAY_FACTOR
        self.time_bucket_minutes = settings.HEATMAP_TIME_BUCKET_MINUTES
    
    async def add_incident_to_heatmap(
        self,
        db: AsyncIOMotorDatabase,
        incident_id: str,
        location: Location,
        severity: str,
        timestamp: datetime
    ):
        """Add incident to heatmap points"""
        # Calculate intensity based on severity
        severity_weights = {
            "low": 1.0,
            "medium": 2.0,
            "high": 3.0,
            "critical": 5.0
        }
        intensity = severity_weights.get(severity, 1.0)
        
        # Create heatmap point
        point = {
            "incident_id": incident_id,
            "college_id": None,  # Will be set from incident
            "location": {
                "type": "Point",
                "coordinates": location.coordinates
            },
            "intensity": intensity,
            "timestamp": timestamp,
            "time_bucket": self._get_time_bucket(timestamp)
        }
        
        # Get college_id from incident
        incident = await db.incidents.find_one({"_id": ObjectId(incident_id)})
        if incident:
            point["college_id"] = incident.get("college_id")
            await db.heatmap_points.insert_one(point)
    
    def _get_time_bucket(self, timestamp: datetime) -> str:
        """Get time bucket string"""
        minutes = (timestamp.hour * 60 + timestamp.minute) // self.time_bucket_minutes
        return f"{timestamp.date()}_{minutes}"
    
    async def compute_heatmap(
        self,
        db: AsyncIOMotorDatabase,
        college_id: str,
        time_range: str = "24h"
    ) -> HeatmapResponse:
        """Compute heatmap for a college within time range"""
        # Calculate time window
        now = datetime.utcnow()
        time_deltas = {
            "1h": timedelta(hours=1),
            "24h": timedelta(hours=24),
            "7d": timedelta(days=7),
            "30d": timedelta(days=30)
        }
        
        delta = time_deltas.get(time_range, timedelta(hours=24))
        start_time = now - delta
        
        # Query heatmap points
        query = {
            "college_id": college_id,
            "timestamp": {"$gte": start_time}
        }
        
        cursor = db.heatmap_points.find(query)
        
        # Aggregate points by location (with decay)
        point_map: Dict[str, Dict[str, Any]] = {}
        
        async for doc in cursor:
            coords = doc["location"]["coordinates"]
            coord_key = f"{coords[0]:.6f},{coords[1]:.6f}"
            
            # Calculate time decay using exponential formula: new_intensity = incident_weight * exp(-time_diff_hours / 12)
            age_hours = (now - doc["timestamp"]).total_seconds() / 3600
            import math
            decayed_intensity = doc["intensity"] * math.exp(-age_hours / 12.0)
            
            if coord_key in point_map:
                point_map[coord_key]["intensity"] += decayed_intensity
            else:
                point_map[coord_key] = {
                    "location": Location(
                        type="Point",
                        coordinates=coords
                    ),
                    "intensity": decayed_intensity,
                    "timestamp": doc["timestamp"]
                }
        
        # Convert to list
        points = [
            HeatmapPoint(
                location=point_data["location"],
                intensity=point_data["intensity"],
                timestamp=point_data["timestamp"]
            )
            for point_data in point_map.values()
        ]
        
        return HeatmapResponse(
            college_id=college_id,
            range=time_range,
            points=points,
            generated_at=now
        )
    
    async def recompute_heatmap(
        self,
        db: AsyncIOMotorDatabase,
        college_id: str
    ):
        """Recompute heatmap from incidents"""
        # Get all incidents for college
        cursor = db.incidents.find({"college_id": college_id})
        
        async for incident in cursor:
            location = Location(**incident["location"])
            severity = incident.get("severity", "medium")
            timestamp = incident["created_at"]
            
            # Check if already in heatmap
            existing = await db.heatmap_points.find_one({
                "incident_id": str(incident["_id"])
            })
            
            if not existing:
                await self.add_incident_to_heatmap(
                    db,
                    str(incident["_id"]),
                    location,
                    severity,
                    timestamp
                )
    
    async def compute_predictive_heatmap(
        self,
        db: AsyncIOMotorDatabase,
        college_id: str
    ) -> List[Dict[str, Any]]:
        """
        Compute predictive heatmap based on last 7 days incidents
        Uses weighted average and grid-based prediction model
        
        Returns:
        List of {lat, lng, predicted_intensity}
        """
        from datetime import timedelta
        import math
        
        # Get last 7 days incidents
        start_date = datetime.utcnow() - timedelta(days=7)
        cursor = db.incidents.find({
            "college_id": college_id,
            "created_at": {"$gte": start_date}
        })
        
        # Create grid (0.001 degree ≈ 111 meters)
        grid_size = 0.001
        grid_points = {}
        
        async for incident in cursor:
            location = incident.get("location", {})
            coords = location.get("coordinates", [])
            if len(coords) < 2:
                continue
            
            lng, lat = coords[0], coords[1]
            
            # Round to grid
            grid_lat = round(lat / grid_size) * grid_size
            grid_lng = round(lng / grid_size) * grid_size
            grid_key = f"{grid_lat:.6f},{grid_lng:.6f}"
            
            # Get severity weight
            severity = incident.get("severity", "medium")
            severity_weights = {
                "low": 1.0,
                "medium": 2.0,
                "high": 3.0,
                "critical": 5.0
            }
            weight = severity_weights.get(severity, 1.0)
            
            # Time decay (more recent = higher weight)
            incident_time = incident.get("created_at")
            if isinstance(incident_time, str):
                incident_time = datetime.fromisoformat(incident_time.replace('Z', '+00:00'))
            age_days = (datetime.utcnow() - incident_time).total_seconds() / 86400
            time_weight = math.exp(-age_days / 7.0)  # Decay over 7 days
            
            if grid_key in grid_points:
                grid_points[grid_key]["intensity"] += weight * time_weight
                grid_points[grid_key]["count"] += 1
            else:
                grid_points[grid_key] = {
                    "lat": grid_lat,
                    "lng": grid_lng,
                    "intensity": weight * time_weight,
                    "count": 1
                }
        
        # Convert to list and normalize
        predictions = []
        max_intensity = max((p["intensity"] for p in grid_points.values()), default=1.0)
        
        for point in grid_points.values():
            # Normalize intensity (0-1 scale)
            normalized_intensity = point["intensity"] / max_intensity if max_intensity > 0 else 0
            
            predictions.append({
                "lat": point["lat"],
                "lng": point["lng"],
                "predicted_intensity": round(normalized_intensity, 3),
                "incident_count": point["count"]
            })
        
        return predictions

