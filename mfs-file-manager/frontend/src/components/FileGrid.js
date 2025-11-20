import React from 'react';
import FileCard from './FileCard';
import './FileGrid.css';

const FileGrid = ({ files, onDownload, onDelete, onRename, onViewDetails, onNavigate }) => {
  if (files.length === 0) {
    return (
      <div className="empty-state">
        <div className="empty-state-icon">📁</div>
        <h3>No files found</h3>
        <p>This directory is empty or no files match your search.</p>
      </div>
    );
  }

  return (
    <div className="file-grid">
      {files.map((file) => (
        <FileCard
          key={file.path}
          file={file}
          onDownload={onDownload}
          onDelete={onDelete}
          onRename={onRename}
          onViewDetails={onViewDetails}
          onNavigate={onNavigate}
        />
      ))}
    </div>
  );
};

export default FileGrid;
