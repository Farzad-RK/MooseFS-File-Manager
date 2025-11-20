import React from 'react';
import Modal from 'react-modal';
import { FiX, FiServer, FiCopy, FiDatabase, FiTarget } from 'react-icons/fi';
import './FileDetailsModal.css';

Modal.setAppElement('#root');

const FileDetailsModal = ({ isOpen, onClose, file }) => {
  if (!file) return null;

  return (
    <Modal
      isOpen={isOpen}
      onRequestClose={onClose}
      className="details-modal"
      overlayClassName="modal-overlay"
    >
      <div className="modal-header">
        <h2>File Details: {file.name || file.filename}</h2>
        <button className="close-button" onClick={onClose}>
          <FiX />
        </button>
      </div>

      <div className="modal-body">
        <div className="details-section">
          <h3><FiDatabase /> MooseFS Information</h3>
          <div className="details-grid">
            <div className="detail-item">
              <span className="detail-label">Chunks:</span>
              <span className="detail-value">{file.chunks || 0}</span>
            </div>
            <div className="detail-item">
              <span className="detail-label">Current Replicas:</span>
              <span className="detail-value">{file.replicas || 0}</span>
            </div>
            <div className="detail-item">
              <span className="detail-label">Replica Goal:</span>
              <span className="detail-value">
                <FiTarget /> {file.replica_goal || 2}
              </span>
            </div>
            {file.storage_class && (
              <div className="detail-item">
                <span className="detail-label">Storage Class:</span>
                <span className="detail-value">{file.storage_class}</span>
              </div>
            )}
          </div>
        </div>

        <div className="details-section">
          <h3><FiServer /> Chunk Servers</h3>
          {file.chunk_servers && file.chunk_servers.length > 0 ? (
            <div className="servers-list">
              {file.chunk_servers.map((server, index) => (
                <div key={index} className="server-item">
                  <FiServer className="server-icon" />
                  <span>{server}</span>
                </div>
              ))}
            </div>
          ) : (
            <p className="no-data">No chunk server information available</p>
          )}
        </div>

        {file.raw_info && (
          <div className="details-section">
            <h3><FiCopy /> Raw Information</h3>
            <div className="raw-info">
              {file.raw_info.note ? (
                <div className="info-note">{file.raw_info.note}</div>
              ) : file.raw_info.raw_output ? (
                <pre>{file.raw_info.raw_output}</pre>
              ) : (
                <pre>{JSON.stringify(file.raw_info, null, 2)}</pre>
              )}
            </div>
          </div>
        )}
      </div>

      <div className="modal-footer">
        <button className="btn btn-primary" onClick={onClose}>
          Close
        </button>
      </div>
    </Modal>
  );
};

export default FileDetailsModal;
