# CampusGuardianX Demo Plan

This document outlines how to test and demonstrate the CampusGuardianX platform.

## 🎯 Prerequisites

1. Backend running (`docker-compose up`)
2. Flutter app running on device/emulator
3. MongoDB accessible
4. Redis running

## 📋 Testing Scenarios

### 1. User Registration & Approval Flow

#### Step 1: Register as Student
1. Open Flutter app
2. Tap "Register"
3. Fill in:
   - Name: "John Doe"
   - Username: "johndoe"
   - Email: "john@example.com"
   - Phone: "1234567890"
   - Role: "Student"
   - Password: "password123"
4. Submit registration
5. **Expected**: Success message, redirect to login

#### Step 2: Register as College Admin
1. Register with:
   - Username: "admin1"
   - Role: "College Admin"
   - Email: "admin@college.edu"
2. **Expected**: Account created, status "pending"

#### Step 3: SuperAdmin Approves Admin
1. Login as SuperAdmin (create manually in database or use API)
2. Navigate to "User Approvals"
3. Find "admin1" in pending list
4. Tap "Approve"
5. **Expected**: Admin status changes to "active"

#### Step 4: Admin Approves Student
1. Login as approved admin
2. Navigate to "User Approvals"
3. Approve "johndoe"
4. **Expected**: Student can now login

### 2. Incident Reporting (Student)

#### Step 1: Report Incident
1. Login as student
2. Tap "Report Incident"
3. Fill in:
   - Category: "Theft"
   - Description: "Laptop stolen from library"
   - Location: Select on map or use current location
   - Upload photo (optional)
   - Toggle "Anonymous" if desired
4. Submit
5. **Expected**: 
   - Incident created
   - Notification sent to wardens/admins
   - Incident appears in admin dashboard

#### Step 2: View My Reports
1. Tap "My Reports"
2. **Expected**: See list of submitted incidents with status

### 3. Panic Button Test

#### Step 1: Trigger Panic
1. Login as student
2. Tap red "PANIC BUTTON" on dashboard
3. Confirm in dialog
4. **Expected**:
   - Emergency alert sent immediately
   - Location recorded
   - Auto-recording starts (if implemented)
   - High-priority notification to security

### 4. Warden/Security Workflow

#### Step 1: View Alerts
1. Login as warden
2. **Expected**: See real-time alert feed with new incidents

#### Step 2: Acknowledge Incident
1. Tap on an incident alert
2. View incident details (location, description, media)
3. Tap "Acknowledge"
4. Add notes (optional)
5. **Expected**:
   - Incident status: "acknowledged"
   - Assigned to current warden
   - Timeline event added

#### Step 3: Navigate to Location
1. From incident detail, tap "View on Map"
2. **Expected**: Google Maps opens with incident location pinned

#### Step 4: Mark as Resolved
1. After handling incident, tap "Mark Safe" or "Resolve"
2. Upload post-incident evidence (optional)
3. **Expected**: Incident status: "closed"

### 5. Admin Dashboard Features

#### Step 1: CCTV Management
1. Login as admin
2. Navigate to "CCTV Management"
3. Tap "Add Camera"
4. Fill in:
   - Name: "Main Gate Camera"
   - Location: Select on map
   - RTSP URL: "rtsp://example.com/stream"
5. Tap "Test Connection"
6. **Expected**: Connection test result (success/failure)

#### Step 2: View All Incidents
1. Navigate to "All Incidents"
2. **Expected**: List of all incidents with filters (status, category, date)

#### Step 3: View Heatmap
1. Navigate to "Heatmap"
2. Select time range: 1h, 24h, 7d, 30d
3. **Expected**: 
   - Map with heat overlay
   - Intensity based on incident frequency and severity
   - Time-decay visualization

#### Step 4: Analytics Dashboard
1. Navigate to "Analytics"
2. **Expected**: 
   - Incident statistics
   - Category breakdown
   - Time-based trends
   - Export PDF option

#### Step 5: Broadcast Alert
1. Navigate to "Broadcast Alerts"
2. Create alert:
   - Title: "Campus Closure"
   - Message: "Campus will be closed tomorrow"
   - Recipients: All students
3. Send
4. **Expected**: Push notification sent to all students

### 6. AI Inference Testing

#### Step 1: Test AI Endpoint (Without Model)
1. Use API client (Postman/curl):
```bash
curl -X POST http://localhost:8000/api/v1/ai/infer \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "image_bytes": "BASE64_ENCODED_IMAGE"
  }'
```
2. **Expected**: 
```json
{
  "model_present": false,
  "message": "Place best.pt in /ml/models/ to enable real inference",
  "detections": [],
  "placeholder": true
}
```

#### Step 2: Test AI Endpoint (With Model)
1. Place `best.pt` in `ml/models/`
2. Restart backend
3. Repeat API call
4. **Expected**: Real detection results with bounding boxes

#### Step 3: Process RTSP Stream
1. As admin, navigate to camera management
2. Select a camera
3. Tap "Start AI Processing"
4. **Expected**: 
   - Celery task queued
   - Background processing starts
   - Detections logged

### 7. Heatmap Engine Test

#### Step 1: Generate Test Data
1. Create multiple incidents at different locations
2. Vary severity levels (low, medium, high, critical)
3. Spread across time (some recent, some older)

#### Step 2: View Heatmap
1. As admin, open heatmap
2. Select "24h" range
3. **Expected**: 
   - Recent incidents show high intensity
   - Older incidents show lower intensity (time decay)
   - Critical incidents show higher intensity

#### Step 3: Time Machine
1. Switch between ranges: 1h → 24h → 7d → 30d
2. **Expected**: Heatmap updates to show data for selected range

### 8. Notification System Test

#### Step 1: FCM Push Notifications
1. Ensure Firebase is configured
2. Register device FCM token (automatic in app)
3. Trigger an incident
4. **Expected**: Push notification received on device

#### Step 2: Telegram Alerts
1. Configure Telegram bot token in `.env`
2. Create incident
3. **Expected**: Telegram message sent to configured chat

### 9. Offline Mode Test

#### Step 1: Report Incident Offline
1. Disable device internet
2. Report an incident
3. **Expected**: 
   - Incident queued locally
   - Success message shown
   - Sync indicator appears

#### Step 2: Sync When Online
1. Re-enable internet
2. **Expected**: 
   - Queued incidents sync automatically
   - Success notification

### 10. Multi-Role Access Control

#### Test Permissions:
1. **Student**:
   - ✅ Can report incidents
   - ✅ Can view own reports
   - ✅ Can view heatmap (own college)
   - ❌ Cannot view other users' reports
   - ❌ Cannot access admin features

2. **Warden**:
   - ✅ Can view all incidents (own college)
   - ✅ Can acknowledge/resolve incidents
   - ✅ Can view alerts feed
   - ❌ Cannot approve users
   - ❌ Cannot manage cameras

3. **Admin**:
   - ✅ Can approve users
   - ✅ Can manage cameras
   - ✅ Can view all incidents
   - ✅ Can view analytics
   - ❌ Cannot approve colleges

4. **SuperAdmin**:
   - ✅ Can approve colleges
   - ✅ Can approve admins
   - ✅ Can view all colleges
   - ✅ Can manage AI models
   - ✅ Can view system health

## 🧪 API Testing with cURL

### Login
```bash
curl -X POST http://localhost:8000/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "username": "johndoe",
    "password": "password123"
  }'
```

### Create Incident
```bash
curl -X POST http://localhost:8000/api/v1/incidents/ \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "college_id": "COLLEGE_ID",
    "location": {
      "type": "Point",
      "coordinates": [77.2090, 28.6139]
    },
    "category": "theft",
    "description": "Test incident",
    "severity": "medium"
  }'
```

### Get Heatmap
```bash
curl -X GET "http://localhost:8000/api/v1/heatmap?college_id=COLLEGE_ID&range=24h" \
  -H "Authorization: Bearer YOUR_TOKEN"
```

## 📊 Expected Results Summary

| Feature | Expected Behavior |
|---------|------------------|
| User Registration | Account created with "pending" status |
| User Approval | Status changes to "active", user can login |
| Incident Reporting | Incident created, notifications sent |
| Panic Button | Emergency alert, location recorded |
| AI Inference (no model) | Placeholder response |
| AI Inference (with model) | Real detections with bounding boxes |
| Heatmap | Time-decay visualization, intensity based on severity |
| Notifications | FCM push + Telegram message |
| Offline Mode | Local queue, auto-sync when online |
| Role Permissions | Enforced at API and UI level |

## 🐛 Common Issues

1. **"Model not found"**: Place `best.pt` in `ml/models/` or system runs in placeholder mode
2. **"MongoDB connection failed"**: Check Docker containers are running
3. **"FCM not working"**: Verify Firebase configuration and server key
4. **"RTSP test fails"**: Check RTSP URL is accessible and credentials are correct

## ✅ Success Criteria

- All user roles can login and access their dashboards
- Incidents can be created and viewed
- Notifications are sent correctly
- Heatmap displays data with time decay
- AI inference works (placeholder or real)
- Offline mode queues and syncs
- Role-based permissions are enforced

