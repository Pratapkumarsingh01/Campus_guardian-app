"""
PDF Report Generation Service
"""

from reportlab.lib.pagesizes import letter, A4
from reportlab.lib import colors
from reportlab.lib.units import inch
from reportlab.platypus import SimpleDocTemplate, Table, TableStyle, Paragraph, Spacer, Image
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.enums import TA_CENTER, TA_LEFT, TA_RIGHT
from io import BytesIO
from typing import Dict, Any, Optional
from datetime import datetime
import os


class PDFService:
    """PDF report generation service"""
    
    def __init__(self):
        self.styles = getSampleStyleSheet()
        self._setup_custom_styles()
    
    def _setup_custom_styles(self):
        """Setup custom paragraph styles"""
        self.title_style = ParagraphStyle(
            'CustomTitle',
            parent=self.styles['Heading1'],
            fontSize=24,
            textColor=colors.HexColor('#195713'),
            spaceAfter=30,
            alignment=TA_CENTER
        )
        
        self.heading_style = ParagraphStyle(
            'CustomHeading',
            parent=self.styles['Heading2'],
            fontSize=16,
            textColor=colors.HexColor('#195713'),
            spaceAfter=12
        )
        
        self.body_style = ParagraphStyle(
            'CustomBody',
            parent=self.styles['BodyText'],
            fontSize=11,
            spaceAfter=12
        )
    
    def generate_incident_report(
        self,
        incident_data: Dict[str, Any],
        output_path: Optional[str] = None
    ) -> BytesIO:
        """
        Generate PDF incident report
        
        Args:
            incident_data: Incident dictionary with all details
            output_path: Optional file path to save PDF
        
        Returns:
            BytesIO buffer with PDF content
        """
        buffer = BytesIO()
        doc = SimpleDocTemplate(buffer, pagesize=A4, topMargin=0.5*inch)
        story = []
        
        # Title
        story.append(Paragraph("CampusGuardianX", self.title_style))
        story.append(Paragraph("Incident Report", self.title_style))
        story.append(Spacer(1, 0.2*inch))
        
        # Incident Details
        story.append(Paragraph("Incident Details", self.heading_style))
        
        incident_info = [
            ["Incident ID:", incident_data.get("id", "N/A")],
            ["Category:", incident_data.get("category", "N/A").upper()],
            ["Severity:", incident_data.get("severity", "N/A").upper()],
            ["Status:", incident_data.get("status", "N/A").upper()],
            ["Reported At:", self._format_datetime(incident_data.get("created_at"))],
            ["Location:", self._format_location(incident_data.get("location"))],
        ]
        
        if incident_data.get("assigned_to"):
            incident_info.append(["Assigned To:", incident_data.get("assigned_to")])
        
        incident_table = Table(incident_info, colWidths=[2*inch, 4*inch])
        incident_table.setStyle(TableStyle([
            ('BACKGROUND', (0, 0), (0, -1), colors.HexColor('#E8F5E9')),
            ('TEXTCOLOR', (0, 0), (-1, -1), colors.black),
            ('ALIGN', (0, 0), (-1, -1), 'LEFT'),
            ('FONTNAME', (0, 0), (0, -1), 'Helvetica-Bold'),
            ('FONTNAME', (1, 0), (1, -1), 'Helvetica'),
            ('FONTSIZE', (0, 0), (-1, -1), 10),
            ('BOTTOMPADDING', (0, 0), (-1, -1), 8),
            ('TOPPADDING', (0, 0), (-1, -1), 8),
            ('GRID', (0, 0), (-1, -1), 0.5, colors.grey),
        ]))
        
        story.append(incident_table)
        story.append(Spacer(1, 0.2*inch))
        
        # Description
        story.append(Paragraph("Description", self.heading_style))
        story.append(Paragraph(incident_data.get("description", "No description provided"), self.body_style))
        story.append(Spacer(1, 0.2*inch))
        
        # AI Results
        ai_result = incident_data.get("ai_result")
        if ai_result:
            story.append(Paragraph("AI Analysis", self.heading_style))
            
            ai_info = []
            if ai_result.get("model_version"):
                ai_info.append(["Model Version:", ai_result.get("model_version")])
            if ai_result.get("confidence"):
                ai_info.append(["Confidence:", f"{ai_result.get('confidence')*100:.1f}%"])
            if ai_result.get("explanation"):
                ai_info.append(["Explanation:", ai_result.get("explanation")])
            
            if ai_info:
                ai_table = Table(ai_info, colWidths=[2*inch, 4*inch])
                ai_table.setStyle(TableStyle([
                    ('BACKGROUND', (0, 0), (0, -1), colors.HexColor('#FFF9C4')),
                    ('TEXTCOLOR', (0, 0), (-1, -1), colors.black),
                    ('ALIGN', (0, 0), (-1, -1), 'LEFT'),
                    ('FONTNAME', (0, 0), (0, -1), 'Helvetica-Bold'),
                    ('FONTSIZE', (0, 0), (-1, -1), 10),
                    ('BOTTOMPADDING', (0, 0), (-1, -1), 8),
                    ('TOPPADDING', (0, 0), (-1, -1), 8),
                    ('GRID', (0, 0), (-1, -1), 0.5, colors.grey),
                ]))
                story.append(ai_table)
                story.append(Spacer(1, 0.2*inch))
            
            # Detections
            detections = ai_result.get("detections", [])
            if detections:
                story.append(Paragraph("Detections", self.heading_style))
                detection_data = [["Class", "Confidence", "Bounding Box"]]
                for det in detections[:10]:  # Limit to 10
                    bbox = det.get("bbox", [])
                    bbox_str = f"[{bbox[0]:.1f}, {bbox[1]:.1f}, {bbox[2]:.1f}, {bbox[3]:.1f}]" if len(bbox) == 4 else "N/A"
                    detection_data.append([
                        det.get("class_name", "Unknown"),
                        f"{det.get('confidence', 0)*100:.1f}%",
                        bbox_str
                    ])
                
                det_table = Table(detection_data, colWidths=[2*inch, 1.5*inch, 2.5*inch])
                det_table.setStyle(TableStyle([
                    ('BACKGROUND', (0, 0), (-1, 0), colors.HexColor('#195713')),
                    ('TEXTCOLOR', (0, 0), (-1, 0), colors.whitesmoke),
                    ('ALIGN', (0, 0), (-1, -1), 'CENTER'),
                    ('FONTNAME', (0, 0), (-1, 0), 'Helvetica-Bold'),
                    ('FONTSIZE', (0, 0), (-1, 0), 11),
                    ('BOTTOMPADDING', (0, 0), (-1, 0), 12),
                    ('BACKGROUND', (0, 1), (-1, -1), colors.beige),
                    ('GRID', (0, 0), (-1, -1), 1, colors.grey),
                ]))
                story.append(det_table)
                story.append(Spacer(1, 0.2*inch))
        
        # Timeline
        timeline_events = incident_data.get("timeline_events", [])
        if timeline_events:
            story.append(Paragraph("Timeline", self.heading_style))
            
            timeline_data = [["Time", "Event", "User"]]
            for event in timeline_events:
                timeline_data.append([
                    self._format_datetime(event.get("timestamp")),
                    event.get("description", "N/A"),
                    event.get("user_name", "N/A")
                ])
            
            timeline_table = Table(timeline_data, colWidths=[1.5*inch, 3.5*inch, 1*inch])
            timeline_table.setStyle(TableStyle([
                ('BACKGROUND', (0, 0), (-1, 0), colors.HexColor('#195713')),
                ('TEXTCOLOR', (0, 0), (-1, 0), colors.whitesmoke),
                ('ALIGN', (0, 0), (-1, -1), 'LEFT'),
                ('FONTNAME', (0, 0), (-1, 0), 'Helvetica-Bold'),
                ('FONTSIZE', (0, 0), (-1, 0), 10),
                ('BACKGROUND', (0, 1), (-1, -1), colors.white),
                ('GRID', (0, 0), (-1, -1), 0.5, colors.grey),
            ]))
            story.append(timeline_table)
            story.append(Spacer(1, 0.2*inch))
        
        # Media
        media_files = incident_data.get("media", [])
        if media_files:
            story.append(Paragraph("Media Files", self.heading_style))
            for media in media_files:
                story.append(Paragraph(f"• {media.get('type', 'unknown').upper()}: {media.get('url', 'N/A')}", self.body_style))
            story.append(Spacer(1, 0.2*inch))
        
        # Footer
        story.append(Spacer(1, 0.3*inch))
        story.append(Paragraph(
            f"Generated on {datetime.utcnow().strftime('%Y-%m-%d %H:%M:%S UTC')}",
            ParagraphStyle('Footer', parent=self.styles['Normal'], fontSize=8, alignment=TA_CENTER, textColor=colors.grey)
        ))
        
        # Build PDF
        doc.build(story)
        buffer.seek(0)
        
        # Save to file if path provided
        if output_path:
            with open(output_path, 'wb') as f:
                f.write(buffer.getvalue())
        
        return buffer
    
    def _format_datetime(self, dt: Any) -> str:
        """Format datetime for display"""
        if isinstance(dt, str):
            try:
                dt = datetime.fromisoformat(dt.replace('Z', '+00:00'))
            except:
                return dt
        if isinstance(dt, datetime):
            return dt.strftime('%Y-%m-%d %H:%M:%S')
        return str(dt)
    
    def _format_location(self, location: Any) -> str:
        """Format location for display"""
        if not location:
            return "N/A"
        if isinstance(location, dict):
            coords = location.get("coordinates", [])
            if len(coords) >= 2:
                return f"Lat: {coords[1]:.6f}, Lng: {coords[0]:.6f}"
        return str(location)

