"""
Data models for MooseFS File Manager
"""
from pydantic import BaseModel, Field
from typing import Optional, List, Dict
from datetime import datetime
from enum import Enum

class FileType(str, Enum):
    FILE = "file"
    DIRECTORY = "directory"

class FileInfo(BaseModel):
    """File information model"""
    name: str = Field(..., description="File name")
    path: str = Field(..., description="Full file path")
    size: int = Field(..., description="File size in bytes")
    type: FileType = Field(..., description="File or directory")
    modified: datetime = Field(..., description="Last modification time")
    created: Optional[datetime] = Field(None, description="Creation time")
    permissions: str = Field(..., description="File permissions")
    
class MFSFileDetails(BaseModel):
    """MooseFS specific file details"""
    filename: str = Field(..., description="File name")
    chunks: int = Field(0, description="Number of chunks")
    replicas: int = Field(0, description="Number of replicas")
    replica_goal: int = Field(0, description="Replica goal")
    storage_class: Optional[str] = Field(None, description="Storage class")
    chunk_servers: List[str] = Field(default_factory=list, description="List of chunk servers")
    raw_info: Dict = Field(default_factory=dict, description="Raw MooseFS file info")
    
class RenameRequest(BaseModel):
    """File rename request model"""
    new_name: str = Field(..., description="New file name", min_length=1, max_length=255)
    
class FileListResponse(BaseModel):
    """Response model for file listing"""
    files: List[FileInfo]
    total: int = Field(..., description="Total number of files")
    path: str = Field(..., description="Current path")
    
class UploadResponse(BaseModel):
    """Response model for file upload"""
    filename: str = Field(..., description="Uploaded file name")
    size: int = Field(..., description="File size in bytes")
    message: str = Field(..., description="Upload status message")
    
class DeleteResponse(BaseModel):
    """Response model for file deletion"""
    filename: str = Field(..., description="Deleted file name")
    message: str = Field(..., description="Deletion status message")
    
class RenameResponse(BaseModel):
    """Response model for file rename"""
    old_name: str = Field(..., description="Original file name")
    new_name: str = Field(..., description="New file name")
    message: str = Field(..., description="Rename status message")

class ErrorResponse(BaseModel):
    """Error response model"""
    error: str = Field(..., description="Error type")
    message: str = Field(..., description="Error message")
    detail: Optional[Dict] = Field(None, description="Additional error details")
