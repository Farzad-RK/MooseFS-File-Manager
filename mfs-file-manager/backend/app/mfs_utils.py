"""
MooseFS specific utilities and functions
"""
import subprocess
import json
import os
import re
from typing import Dict, List, Optional
from pathlib import Path
import logging

logger = logging.getLogger(__name__)

class MFSUtils:
    """Utilities for interacting with MooseFS"""
    
    @staticmethod
    def get_file_info(filepath: str) -> Dict:
        """
        Get MooseFS file information using mfsfileinfo command
        
        Args:
            filepath: Path to the file in MooseFS
            
        Returns:
            Dictionary containing MooseFS file information
        """
        try:
            # Check if file exists
            if not os.path.exists(filepath):
                raise FileNotFoundError(f"File not found: {filepath}")
            
            # Try to run mfsfileinfo command
            result = subprocess.run(
                ["mfsfileinfo", filepath],
                capture_output=True,
                text=True,
                timeout=10
            )
            
            if result.returncode != 0:
                # If mfsfileinfo is not available, return basic info
                logger.warning(f"mfsfileinfo command failed: {result.stderr}")
                return MFSUtils._get_basic_info(filepath)
            
            # Parse mfsfileinfo output
            return MFSUtils._parse_mfsfileinfo(result.stdout, filepath)
            
        except subprocess.TimeoutExpired:
            logger.error(f"Timeout getting file info for {filepath}")
            return MFSUtils._get_basic_info(filepath)
        except FileNotFoundError as e:
            logger.error(f"mfsfileinfo command not found or file not found: {e}")
            return MFSUtils._get_basic_info(filepath)
        except Exception as e:
            logger.error(f"Error getting file info: {e}")
            return MFSUtils._get_basic_info(filepath)
    
    @staticmethod
    def _parse_mfsfileinfo(output: str, filepath: str) -> Dict:
        """
        Parse mfsfileinfo command output
        
        Example output:
        /mnt/mfs/test.txt:
            chunk 0: 0000000000000001_00000001 / (id:1 ver:1)
                copy 1: chunkserver1:9422
                copy 2: chunkserver2:9422
        """
        info = {
            "filename": os.path.basename(filepath),
            "chunks": 0,
            "replicas": 0,
            "replica_goal": 2,  # Default MooseFS replica goal
            "chunk_servers": [],
            "raw_output": output
        }
        
        try:
            lines = output.strip().split('\n')
            
            # Count chunks
            chunk_pattern = r'chunk\s+\d+:'
            chunks = re.findall(chunk_pattern, output)
            info["chunks"] = len(chunks)
            
            # Count copies/replicas and extract chunk servers
            copy_pattern = r'copy\s+\d+:\s+([^:]+):(\d+)'
            copies = re.findall(copy_pattern, output)
            
            if copies:
                info["replicas"] = len(copies)
                info["chunk_servers"] = list(set([server for server, port in copies]))
            
            # Try to get replica goal (if available in output)
            goal_pattern = r'goal:\s*(\d+)'
            goal_match = re.search(goal_pattern, output)
            if goal_match:
                info["replica_goal"] = int(goal_match.group(1))
            
        except Exception as e:
            logger.error(f"Error parsing mfsfileinfo output: {e}")
        
        return info
    
    @staticmethod
    def _get_basic_info(filepath: str) -> Dict:
        """
        Get basic file information when mfsfileinfo is not available
        """
        try:
            stat = os.stat(filepath)
            return {
                "filename": os.path.basename(filepath),
                "chunks": 1 if stat.st_size > 0 else 0,
                "replicas": 1,  # Assume at least 1 replica
                "replica_goal": 2,  # Default MooseFS replica goal
                "chunk_servers": ["unknown"],
                "raw_output": "mfsfileinfo not available",
                "note": "MooseFS client tools not available. Showing basic file info."
            }
        except Exception as e:
            logger.error(f"Error getting basic file info: {e}")
            return {
                "filename": os.path.basename(filepath),
                "chunks": 0,
                "replicas": 0,
                "replica_goal": 0,
                "chunk_servers": [],
                "raw_output": str(e),
                "error": "Could not retrieve file information"
            }
    
    @staticmethod
    def get_mfs_stats() -> Dict:
        """
        Get MooseFS filesystem statistics
        """
        try:
            mfs_path = os.getenv("MFS_MOUNT_PATH", "/mnt/mfs")
            
            # Get filesystem stats using df
            result = subprocess.run(
                ["df", "-h", mfs_path],
                capture_output=True,
                text=True,
                timeout=5
            )
            
            if result.returncode == 0:
                lines = result.stdout.strip().split('\n')
                if len(lines) > 1:
                    # Parse df output
                    parts = lines[1].split()
                    if len(parts) >= 6:
                        return {
                            "filesystem": parts[0],
                            "size": parts[1],
                            "used": parts[2],
                            "available": parts[3],
                            "use_percent": parts[4],
                            "mount_point": parts[5]
                        }
            
            return {"error": "Could not retrieve filesystem stats"}
            
        except Exception as e:
            logger.error(f"Error getting MFS stats: {e}")
            return {"error": str(e)}
    
    @staticmethod
    def check_mfs_mount() -> bool:
        """
        Check if MooseFS is properly mounted
        """
        try:
            mfs_path = os.getenv("MFS_MOUNT_PATH", "/mnt/mfs")
            
            # Check if path exists and is accessible
            if not os.path.exists(mfs_path):
                return False
            
            # Check if it's a mount point
            result = subprocess.run(
                ["mountpoint", "-q", mfs_path],
                capture_output=True,
                timeout=5
            )
            
            return result.returncode == 0
            
        except Exception as e:
            logger.error(f"Error checking MFS mount: {e}")
            return False

# Initialize MFS utilities
mfs_utils = MFSUtils()
