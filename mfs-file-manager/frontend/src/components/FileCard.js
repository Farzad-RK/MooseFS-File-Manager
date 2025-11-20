import React, { useState } from 'react';
import { format } from 'date-fns';
import { 
  FiFile, FiFolder, FiDownload, FiTrash2, FiEdit3, 
  FiInfo, FiMoreVertical, FiFileText, FiImage, 
  FiMusic, FiVideo, FiArchive, FiCode 
} from 'react-icons/fi';
import './FileCard.css';

const FileCard = ({ file, onDownload, onDelete, onRename, onViewDetails, onNavigate }) => {
  const [isRenaming, setIsRenaming] = useState(false);
  const [newName, setNewName] = useState(file.name);
  const [showMenu, setShowMenu] = useState(false);

  // Get file icon based on extension
  const getFileIcon = (filename, isDirectory) => {
    if (isDirectory) return <FiFolder className="file-icon folder-icon" />;
    
    const ext = filename.split('.').pop().toLowerCase();
    const iconMap = {
      'txt': FiFileText,
      'md': FiFileText,
      'pdf': FiFileText,
      'doc': FiFileText,
      'docx': FiFileText,
      'jpg': FiImage,
      'jpeg': FiImage,
      'png': FiImage,
      'gif': FiImage,
      'svg': FiImage,
      'mp3': FiMusic,
      'wav': FiMusic,
      'mp4': FiVideo,
      'avi': FiVideo,
      'mov': FiVideo,
      'zip': FiArchive,
      'tar': FiArchive,
      'gz': FiArchive,
      'js': FiCode,
      'py': FiCode,
      'html': FiCode,
      'css': FiCode,
      'json': FiCode,
    };
    
    const IconComponent = iconMap[ext] || FiFile;
    return <IconComponent className="file-icon" />;
  };

  // Format file size
  const formatSize = (bytes) => {
    if (bytes === 0) return '0 B';
    const k = 1024;
    const sizes = ['B', 'KB', 'MB', 'GB', 'TB'];
    const i = Math.floor(Math.log(bytes) / Math.log(k));
    return parseFloat((bytes / Math.pow(k, i)).toFixed(2)) + ' ' + sizes[i];
  };

  // Handle rename
  const handleRename = () => {
    if (newName && newName !== file.name) {
      onRename(file.name, newName);
    }
    setIsRenaming(false);
  };

  // Handle card click
  const handleCardClick = () => {
    if (file.type === 'directory') {
      onNavigate(file.name);
    }
  };

  return (
    <div className="file-card" onClick={handleCardClick}>
      <div className="file-card-header">
        {getFileIcon(file.name, file.type === 'directory')}
        <button
          className="menu-button"
          onClick={(e) => {
            e.stopPropagation();
            setShowMenu(!showMenu);
          }}
        >
          <FiMoreVertical />
        </button>
        
        {showMenu && (
          <div className="dropdown-menu" onClick={(e) => e.stopPropagation()}>
            {file.type === 'file' && (
              <button onClick={() => { onDownload(file.name); setShowMenu(false); }}>
                <FiDownload /> Download
              </button>
            )}
            <button onClick={() => { setIsRenaming(true); setShowMenu(false); }}>
              <FiEdit3 /> Rename
            </button>
            <button onClick={() => { onViewDetails(file.name); setShowMenu(false); }}>
              <FiInfo /> Details
            </button>
            <button 
              className="danger" 
              onClick={() => { onDelete(file.name); setShowMenu(false); }}
            >
              <FiTrash2 /> Delete
            </button>
          </div>
        )}
      </div>

      <div className="file-card-body">
        {isRenaming ? (
          <input
            type="text"
            value={newName}
            onChange={(e) => setNewName(e.target.value)}
            onBlur={handleRename}
            onKeyPress={(e) => e.key === 'Enter' && handleRename()}
            onClick={(e) => e.stopPropagation()}
            autoFocus
            className="rename-input"
          />
        ) : (
          <h3 className="file-name" title={file.name}>
            {file.name}
          </h3>
        )}
        
        <div className="file-meta">
          <span className="file-size">{formatSize(file.size)}</span>
          <span className="file-date">
            {format(new Date(file.modified), 'MMM dd, yyyy')}
          </span>
        </div>
        
        <div className="file-permissions">{file.permissions}</div>
      </div>

      {file.type === 'file' && (
        <div className="file-card-actions">
          <button
            className="action-button"
            onClick={(e) => {
              e.stopPropagation();
              onDownload(file.name);
            }}
            title="Download"
          >
            <FiDownload />
          </button>
          <button
            className="action-button"
            onClick={(e) => {
              e.stopPropagation();
              onViewDetails(file.name);
            }}
            title="Details"
          >
            <FiInfo />
          </button>
        </div>
      )}
    </div>
  );
};

export default FileCard;
