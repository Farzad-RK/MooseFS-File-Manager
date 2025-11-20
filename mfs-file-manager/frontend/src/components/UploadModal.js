import React, { useCallback } from 'react';
import Modal from 'react-modal';
import { useDropzone } from 'react-dropzone';
import { FiUploadCloud, FiX, FiFile } from 'react-icons/fi';
import './UploadModal.css';

Modal.setAppElement('#root');

const UploadModal = ({ isOpen, onClose, onUpload }) => {
  const onDrop = useCallback((acceptedFiles) => {
    onUpload(acceptedFiles);
  }, [onUpload]);

  const { getRootProps, getInputProps, isDragActive, acceptedFiles } = useDropzone({
    onDrop,
    multiple: true
  });

  const formatSize = (bytes) => {
    if (bytes === 0) return '0 B';
    const k = 1024;
    const sizes = ['B', 'KB', 'MB', 'GB'];
    const i = Math.floor(Math.log(bytes) / Math.log(k));
    return parseFloat((bytes / Math.pow(k, i)).toFixed(2)) + ' ' + sizes[i];
  };

  return (
    <Modal
      isOpen={isOpen}
      onRequestClose={onClose}
      className="upload-modal"
      overlayClassName="modal-overlay"
    >
      <div className="modal-header">
        <h2>Upload Files</h2>
        <button className="close-button" onClick={onClose}>
          <FiX />
        </button>
      </div>

      <div className="modal-body">
        <div
          {...getRootProps()}
          className={`dropzone ${isDragActive ? 'active' : ''}`}
        >
          <input {...getInputProps()} />
          <FiUploadCloud className="dropzone-icon" />
          <p className="dropzone-text">
            {isDragActive
              ? 'Drop files here...'
              : 'Drag & drop files here, or click to select'}
          </p>
          <p className="dropzone-hint">
            You can upload multiple files at once
          </p>
        </div>

        {acceptedFiles.length > 0 && (
          <div className="selected-files">
            <h3>Selected Files ({acceptedFiles.length})</h3>
            <div className="files-list">
              {acceptedFiles.map((file, index) => (
                <div key={index} className="selected-file">
                  <FiFile className="file-icon" />
                  <span className="file-name">{file.name}</span>
                  <span className="file-size">{formatSize(file.size)}</span>
                </div>
              ))}
            </div>
          </div>
        )}
      </div>

      <div className="modal-footer">
        <button className="btn btn-secondary" onClick={onClose}>
          Cancel
        </button>
        <button
          className="btn btn-primary"
          onClick={() => onUpload(acceptedFiles)}
          disabled={acceptedFiles.length === 0}
        >
          Upload {acceptedFiles.length > 0 && `(${acceptedFiles.length})`}
        </button>
      </div>
    </Modal>
  );
};

export default UploadModal;
