"""
AI Severity Scoring Service
Calculates incident severity based on AI detections, time, and movement patterns
"""

from typing import Dict, Any, List
from datetime import datetime
import math


class AISeverityService:
    """AI-based severity scoring service"""
    
    # Category base risk scores
    CATEGORY_WEIGHTS = {
        "fight": 3.0,
        "assault": 3.0,
        "harassment": 2.0,
        "theft": 2.0,
        "vandalism": 1.5,
        "suspicious_activity": 1.5,
        "trespassing": 1.0,
        "crowd": 1.0,
        "medical_emergency": 2.5,
        "fire": 4.0,
        "other": 1.0,
    }
    
    def calculate_severity(
        self,
        category: str,
        ai_detections: List[Dict[str, Any]],
        timestamp: datetime,
        location: Dict[str, Any] = None
    ) -> Dict[str, Any]:
        """
        Calculate severity score and level
        
        Formula:
        severity = base_risk_score * model_confidence * movement_factor * time_factor
        
        Returns:
        {
            "severity_level": "low" | "medium" | "high" | "critical",
            "severity_score": float,
            "base_risk_score": float,
            "model_confidence": float,
            "movement_factor": float,
            "time_factor": float,
            "explanation": str
        }
        """
        # Base risk score from category
        base_risk_score = self.CATEGORY_WEIGHTS.get(category, 1.0)
        
        # Model confidence (average of all detections)
        model_confidence = self._calculate_model_confidence(ai_detections)
        
        # Movement factor (based on object speed or aggression patterns)
        movement_factor = self._calculate_movement_factor(ai_detections)
        
        # Time factor (1.5x at night, 1.0x during day)
        time_factor = self._calculate_time_factor(timestamp)
        
        # Calculate final severity score
        severity_score = base_risk_score * model_confidence * movement_factor * time_factor
        
        # Determine severity level
        if severity_score >= 8.0:
            severity_level = "critical"
        elif severity_score >= 5.0:
            severity_level = "high"
        elif severity_score >= 2.5:
            severity_level = "medium"
        else:
            severity_level = "low"
        
        # Generate explanation
        explanation = self._generate_severity_explanation(
            severity_level,
            severity_score,
            base_risk_score,
            model_confidence,
            movement_factor,
            time_factor,
            category
        )
        
        return {
            "severity_level": severity_level,
            "severity_score": round(severity_score, 2),
            "base_risk_score": round(base_risk_score, 2),
            "model_confidence": round(model_confidence, 2),
            "movement_factor": round(movement_factor, 2),
            "time_factor": round(time_factor, 2),
            "explanation": explanation
        }
    
    def _calculate_model_confidence(self, detections: List[Dict[str, Any]]) -> float:
        """Calculate average confidence from AI detections"""
        if not detections:
            return 0.5  # Default if no detections
        
        confidences = [d.get("confidence", 0.0) for d in detections if "confidence" in d]
        if not confidences:
            return 0.5
        
        return sum(confidences) / len(confidences)
    
    def _calculate_movement_factor(self, detections: List[Dict[str, Any]]) -> float:
        """Calculate movement factor based on object speed or aggression patterns"""
        if not detections:
            return 1.0
        
        # Look for movement indicators in detections
        movement_indicators = []
        for detection in detections:
            # Check for speed/velocity in metadata
            if "speed" in detection.get("metadata", {}):
                speed = detection["metadata"]["speed"]
                if speed > 5.0:  # Fast movement
                    movement_indicators.append(1.5)
                elif speed > 2.0:
                    movement_indicators.append(1.2)
                else:
                    movement_indicators.append(1.0)
            
            # Check for aggressive patterns
            class_name = detection.get("class_name", "").lower()
            if any(word in class_name for word in ["fight", "assault", "violent", "aggressive"]):
                movement_indicators.append(1.8)
            elif any(word in class_name for word in ["run", "chase", "flee"]):
                movement_indicators.append(1.4)
            else:
                movement_indicators.append(1.0)
        
        if movement_indicators:
            return max(movement_indicators)  # Use highest indicator
        return 1.0
    
    def _calculate_time_factor(self, timestamp: datetime) -> float:
        """Calculate time factor (1.5x at night, 1.0x during day)"""
        hour = timestamp.hour
        
        # Night time: 8 PM to 6 AM (20:00 to 05:59)
        if hour >= 20 or hour < 6:
            return 1.5
        return 1.0
    
    def _generate_severity_explanation(
        self,
        severity_level: str,
        severity_score: float,
        base_risk_score: float,
        model_confidence: float,
        movement_factor: float,
        time_factor: float,
        category: str
    ) -> str:
        """Generate human-readable severity explanation"""
        parts = []
        
        # Base risk
        parts.append(f"Category '{category}' has base risk score of {base_risk_score}")
        
        # Model confidence
        if model_confidence >= 0.8:
            parts.append(f"AI model detected threat with {model_confidence*100:.0f}% confidence")
        elif model_confidence >= 0.5:
            parts.append(f"AI model detected potential threat with {model_confidence*100:.0f}% confidence")
        else:
            parts.append(f"AI model has low confidence ({model_confidence*100:.0f}%)")
        
        # Movement factor
        if movement_factor > 1.5:
            parts.append("Significant aggressive movement detected")
        elif movement_factor > 1.2:
            parts.append("Moderate movement patterns detected")
        
        # Time factor
        if time_factor > 1.0:
            parts.append("Incident occurred during night hours (increased risk)")
        
        # Final severity
        parts.append(f"Overall severity: {severity_level.upper()} (score: {severity_score:.2f})")
        
        return ". ".join(parts) + "."


class AIExplanationGenerator:
    """Generate human-readable AI explanations"""
    
    @staticmethod
    def generate_explanation(detections: List[Dict[str, Any]], model_present: bool) -> str:
        """
        Generate human-readable explanation from AI detections
        
        Example:
        "Detected violent motion between 2 subjects with 87% confidence. 
        Significant aggressive arm movement detected. Recommended immediate action."
        """
        if not model_present:
            return "AI model not available. Using manual severity assessment."
        
        if not detections:
            return "No threats detected by AI model. Incident classified based on category and reporter description."
        
        explanations = []
        
        # Group detections by class
        detection_groups = {}
        for det in detections:
            class_name = det.get("class_name", "unknown")
            if class_name not in detection_groups:
                detection_groups[class_name] = []
            detection_groups[class_name].append(det)
        
        # Generate explanation for each group
        for class_name, group in detection_groups.items():
            count = len(group)
            avg_confidence = sum(d.get("confidence", 0.0) for d in group) / count
            
            # Determine threat level
            threat_keywords = ["fight", "assault", "violent", "weapon", "aggressive"]
            is_threat = any(keyword in class_name.lower() for keyword in threat_keywords)
            
            if is_threat:
                explanations.append(
                    f"Detected {class_name} involving {count} subject(s) with "
                    f"{avg_confidence*100:.0f}% confidence. "
                    f"Significant aggressive movement detected."
                )
            else:
                explanations.append(
                    f"Detected {class_name} ({count} instance(s)) with "
                    f"{avg_confidence*100:.0f}% confidence."
                )
        
        # Add recommendation
        max_confidence = max((d.get("confidence", 0.0) for d in detections), default=0.0)
        if max_confidence >= 0.8:
            explanations.append("Recommended immediate action.")
        elif max_confidence >= 0.6:
            explanations.append("Recommended investigation.")
        else:
            explanations.append("Low confidence detection - manual review recommended.")
        
        return " ".join(explanations)

