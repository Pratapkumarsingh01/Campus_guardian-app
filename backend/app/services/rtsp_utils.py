"""
RTSP Utilities - Stream testing and encryption
"""

import cv2
import time
from typing import Tuple, Optional
from cryptography.fernet import Fernet
import base64
import os
from app.core.config import settings

# Generate encryption key (should be stored in env in production)
_encryption_key = os.getenv("RTSP_ENCRYPTION_KEY", Fernet.generate_key().decode())
_cipher = Fernet(_encryption_key.encode() if isinstance(_encryption_key, str) else _encryption_key)


def encrypt_rtsp_url(rtsp_url: str) -> str:
    """Encrypt RTSP URL for storage"""
    encrypted = _cipher.encrypt(rtsp_url.encode())
    return base64.b64encode(encrypted).decode()


def decrypt_rtsp_url(encrypted_url: str) -> str:
    """Decrypt RTSP URL"""
    try:
        encrypted_bytes = base64.b64decode(encrypted_url.encode())
        decrypted = _cipher.decrypt(encrypted_bytes)
        return decrypted.decode()
    except Exception as e:
        print(f"RTSP decryption error: {e}")
        return ""


async def test_rtsp_stream(rtsp_url: str, timeout: int = 10) -> Tuple[bool, str, Optional[float]]:
    """
    Test RTSP stream connection
    
    Returns:
        (success, message, latency_ms)
    """
    start_time = time.time()
    
    try:
        # Open video capture
        cap = cv2.VideoCapture(rtsp_url)
        cap.set(cv2.CAP_PROP_TIMEOUT, timeout * 1000)
        
        # Try to read a frame
        ret, frame = cap.read()
        latency = (time.time() - start_time) * 1000
        
        cap.release()
        
        if ret and frame is not None:
            return True, "Stream is accessible", latency
        else:
            return False, "Stream opened but no frame received", latency
    
    except Exception as e:
        latency = (time.time() - start_time) * 1000
        return False, f"Error: {str(e)}", latency

