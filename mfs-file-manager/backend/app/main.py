"""
FastAPI backend for MooseFS File Manager
"""
from fastapi import FastAPI, File, UploadFile, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from typing import List, Optional
import os
from pathlib import Path

from .routes import router
from .models import FileInfo

app = FastAPI(title="MooseFS File Manager API", version="1.0.0")

# Configure CORS
app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://localhost:3000", "http://frontend:3000"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Include routes
app.include_router(router, prefix="/api")

@app.get("/")
async def root():
    """Root endpoint"""
    return {
        "message": "MooseFS File Manager API",
        "version": "1.0.0",
        "docs": "/docs"
    }

@app.get("/health")
async def health_check():
    """Health check endpoint"""
    mfs_path = os.getenv("MFS_MOUNT_PATH", "/mnt/mfs")
    
    try:
        # Check if MooseFS mount is accessible
        if not os.path.exists(mfs_path):
            return {
                "status": "unhealthy",
                "message": f"MooseFS mount path {mfs_path} does not exist"
            }
        
        if not os.path.isdir(mfs_path):
            return {
                "status": "unhealthy",
                "message": f"MooseFS mount path {mfs_path} is not a directory"
            }
        
        # Try to list files to ensure mount is working
        os.listdir(mfs_path)
        
        return {
            "status": "healthy",
            "message": "All systems operational",
            "mfs_path": mfs_path
        }
    except Exception as e:
        return {
            "status": "unhealthy",
            "message": f"Error accessing MooseFS: {str(e)}"
        }

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
