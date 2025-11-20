"""
API routes for MooseFS File Manager
"""
from fastapi import APIRouter, File, UploadFile, HTTPException, Query, Response
from fastapi.responses import FileResponse, StreamingResponse
from typing import List, Optional
import os
import shutil
from pathlib import Path
from datetime import datetime
import stat
import mimetypes
import aiofiles
import logging

from .models import (
    FileInfo, FileType, MFSFileDetails, RenameRequest,
    FileListResponse, UploadResponse, DeleteResponse, RenameResponse
)
from .mfs_utils import mfs_utils

logger = logging.getLogger(__name__)

router = APIRouter()

# Get MFS mount path from environment
MFS_MOUNT_PATH = os.getenv("MFS_MOUNT_PATH", "/mnt/mfs")

def get_file_info(filepath: Path) -> FileInfo:
    """Convert file path to FileInfo object"""
    try:
        stat_info = filepath.stat()
        return FileInfo(
            name=filepath.name,
            path=str(filepath),
            size=stat_info.st_size,
            type=FileType.DIRECTORY if filepath.is_dir() else FileType.FILE,
            modified=datetime.fromtimestamp(stat_info.st_mtime),
            created=datetime.fromtimestamp(stat_info.st_ctime),
            permissions=stat.filemode(stat_info.st_mode)
        )
    except Exception as e:
        logger.error(f"Error getting file info for {filepath}: {e}")
        raise

@router.get("/files", response_model=FileListResponse)
async def list_files(
    path: Optional[str] = Query(None, description="Subdirectory path"),
    show_hidden: bool = Query(False, description="Show hidden files")
):
    """
    List all files in the MooseFS mount directory
    """
    try:
        # Construct the full path
        if path:
            full_path = Path(MFS_MOUNT_PATH) / path
        else:
            full_path = Path(MFS_MOUNT_PATH)
        
        # Validate path
        if not full_path.exists():
            raise HTTPException(status_code=404, detail=f"Path not found: {path or '/'}")
        
        if not full_path.is_dir():
            raise HTTPException(status_code=400, detail="Path is not a directory")
        
        # List files
        files = []
        for item in full_path.iterdir():
            # Skip hidden files if requested
            if not show_hidden and item.name.startswith('.'):
                continue
            
            try:
                file_info = get_file_info(item)
                files.append(file_info)
            except Exception as e:
                logger.warning(f"Skipping file {item}: {e}")
                continue
        
        # Sort files (directories first, then by name)
        files.sort(key=lambda x: (x.type != FileType.DIRECTORY, x.name.lower()))
        
        return FileListResponse(
            files=files,
            total=len(files),
            path=str(full_path.relative_to(MFS_MOUNT_PATH)) if full_path != Path(MFS_MOUNT_PATH) else "/"
        )
        
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Error listing files: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.post("/files/upload", response_model=UploadResponse)
async def upload_file(
    file: UploadFile = File(...),
    path: Optional[str] = Query(None, description="Subdirectory path to upload to")
):
    """
    Upload a file to MooseFS
    """
    try:
        # Construct the full path
        if path:
            upload_dir = Path(MFS_MOUNT_PATH) / path
        else:
            upload_dir = Path(MFS_MOUNT_PATH)
        
        # Validate upload directory
        if not upload_dir.exists():
            raise HTTPException(status_code=404, detail=f"Upload path not found: {path or '/'}")
        
        if not upload_dir.is_dir():
            raise HTTPException(status_code=400, detail="Upload path is not a directory")
        
        # Construct file path
        file_path = upload_dir / file.filename
        
        # Check if file already exists
        if file_path.exists():
            raise HTTPException(status_code=409, detail=f"File already exists: {file.filename}")
        
        # Save the uploaded file
        file_size = 0
        async with aiofiles.open(file_path, 'wb') as f:
            while chunk := await file.read(1024 * 1024):  # Read in 1MB chunks
                await f.write(chunk)
                file_size += len(chunk)
        
        return UploadResponse(
            filename=file.filename,
            size=file_size,
            message=f"File uploaded successfully to {file_path}"
        )
        
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Error uploading file: {e}")
        # Try to clean up if file was partially uploaded
        if 'file_path' in locals() and file_path.exists():
            try:
                file_path.unlink()
            except:
                pass
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/files/{filename:path}/download")
async def download_file(filename: str):
    """
    Download a file from MooseFS
    """
    try:
        file_path = Path(MFS_MOUNT_PATH) / filename
        
        # Validate file exists
        if not file_path.exists():
            raise HTTPException(status_code=404, detail=f"File not found: {filename}")
        
        if not file_path.is_file():
            raise HTTPException(status_code=400, detail="Path is not a file")
        
        # Guess the media type
        media_type, _ = mimetypes.guess_type(str(file_path))
        if not media_type:
            media_type = "application/octet-stream"
        
        return FileResponse(
            path=str(file_path),
            media_type=media_type,
            filename=file_path.name
        )
        
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Error downloading file: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.delete("/files/{filename:path}", response_model=DeleteResponse)
async def delete_file(filename: str):
    """
    Delete a file from MooseFS
    """
    try:
        file_path = Path(MFS_MOUNT_PATH) / filename
        
        # Validate file exists
        if not file_path.exists():
            raise HTTPException(status_code=404, detail=f"File not found: {filename}")
        
        # Delete file or directory
        if file_path.is_file():
            file_path.unlink()
        elif file_path.is_dir():
            # Check if directory is empty
            if any(file_path.iterdir()):
                raise HTTPException(status_code=400, detail="Directory is not empty")
            file_path.rmdir()
        
        return DeleteResponse(
            filename=filename,
            message=f"File deleted successfully: {filename}"
        )
        
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Error deleting file: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.put("/files/{filename:path}/rename", response_model=RenameResponse)
async def rename_file(filename: str, request: RenameRequest):
    """
    Rename a file in MooseFS
    """
    try:
        old_path = Path(MFS_MOUNT_PATH) / filename
        
        # Validate file exists
        if not old_path.exists():
            raise HTTPException(status_code=404, detail=f"File not found: {filename}")
        
        # Construct new path
        new_path = old_path.parent / request.new_name
        
        # Check if new name already exists
        if new_path.exists():
            raise HTTPException(status_code=409, detail=f"File already exists: {request.new_name}")
        
        # Rename the file
        old_path.rename(new_path)
        
        return RenameResponse(
            old_name=filename,
            new_name=request.new_name,
            message=f"File renamed successfully from {filename} to {request.new_name}"
        )
        
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Error renaming file: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/files/{filename:path}/details", response_model=MFSFileDetails)
async def get_file_details(filename: str):
    """
    Get MooseFS specific details about a file (replicas, chunks, etc.)
    """
    try:
        file_path = Path(MFS_MOUNT_PATH) / filename
        
        # Validate file exists
        if not file_path.exists():
            raise HTTPException(status_code=404, detail=f"File not found: {filename}")
        
        # Get MooseFS file information
        mfs_info = mfs_utils.get_file_info(str(file_path))
        
        return MFSFileDetails(
            filename=filename,
            chunks=mfs_info.get("chunks", 0),
            replicas=mfs_info.get("replicas", 0),
            replica_goal=mfs_info.get("replica_goal", 2),
            storage_class=mfs_info.get("storage_class"),
            chunk_servers=mfs_info.get("chunk_servers", []),
            raw_info=mfs_info
        )
        
    except HTTPException:
        raise
    except Exception as e:
        logger.error(f"Error getting file details: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/mfs/stats")
async def get_mfs_stats():
    """
    Get MooseFS filesystem statistics
    """
    try:
        stats = mfs_utils.get_mfs_stats()
        return stats
    except Exception as e:
        logger.error(f"Error getting MFS stats: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@router.get("/mfs/status")
async def get_mfs_status():
    """
    Check MooseFS mount status
    """
    try:
        is_mounted = mfs_utils.check_mfs_mount()
        return {
            "mounted": is_mounted,
            "mount_path": MFS_MOUNT_PATH,
            "accessible": os.access(MFS_MOUNT_PATH, os.R_OK | os.W_OK)
        }
    except Exception as e:
        logger.error(f"Error checking MFS status: {e}")
        raise HTTPException(status_code=500, detail=str(e))
