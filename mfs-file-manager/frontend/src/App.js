import React, { useState, useEffect, useCallback } from 'react';
import axios from 'axios';
import toast, { Toaster } from 'react-hot-toast';
import './App.css';
import FileGrid from './components/FileGrid';
import UploadModal from './components/UploadModal';
import FileDetailsModal from './components/FileDetailsModal';
import { FiUpload, FiRefreshCw, FiHardDrive, FiFolder } from 'react-icons/fi';

// Configure axios
axios.defaults.baseURL = process.env.REACT_APP_API_URL || 'http://localhost:8000/api';

function App() {
  const [files, setFiles] = useState([]);
  const [loading, setLoading] = useState(false);
  const [currentPath, setCurrentPath] = useState('/');
  const [uploadModalOpen, setUploadModalOpen] = useState(false);
  const [detailsModalOpen, setDetailsModalOpen] = useState(false);
  const [selectedFile, setSelectedFile] = useState(null);
  const [mfsStats, setMfsStats] = useState(null);
  const [searchTerm, setSearchTerm] = useState('');

  // Load files from the backend
  const loadFiles = useCallback(async () => {
    setLoading(true);
    try {
      const response = await axios.get('/files', {
        params: { path: currentPath === '/' ? null : currentPath }
      });
      setFiles(response.data.files);
    } catch (error) {
      toast.error('Failed to load files: ' + (error.response?.data?.detail || error.message));
    } finally {
      setLoading(false);
    }
  }, [currentPath]);

  // Load MFS stats
  const loadMfsStats = async () => {
    try {
      const response = await axios.get('/mfs/stats');
      setMfsStats(response.data);
    } catch (error) {
      console.error('Failed to load MFS stats:', error);
    }
  };

  // Load files on component mount and path change
  useEffect(() => {
    loadFiles();
    loadMfsStats();
  }, [loadFiles]);

  // Handle file upload
  const handleUpload = async (files) => {
    const uploadPromises = files.map(async (file) => {
      const formData = new FormData();
      formData.append('file', file);
      
      try {
        await axios.post('/files/upload', formData, {
          params: { path: currentPath === '/' ? null : currentPath },
          headers: { 'Content-Type': 'multipart/form-data' }
        });
        toast.success(`Uploaded ${file.name}`);
        return true;
      } catch (error) {
        toast.error(`Failed to upload ${file.name}: ${error.response?.data?.detail || error.message}`);
        return false;
      }
    });

    const results = await Promise.all(uploadPromises);
    if (results.some(r => r)) {
      loadFiles();
    }
    setUploadModalOpen(false);
  };

  // Handle file download
  const handleDownload = async (filename) => {
    try {
      const response = await axios.get(`/files/${filename}/download`, {
        responseType: 'blob'
      });
      
      // Create download link
      const url = window.URL.createObjectURL(new Blob([response.data]));
      const link = document.createElement('a');
      link.href = url;
      link.setAttribute('download', filename.split('/').pop());
      document.body.appendChild(link);
      link.click();
      link.remove();
      window.URL.revokeObjectURL(url);
      
      toast.success(`Downloaded ${filename}`);
    } catch (error) {
      toast.error(`Failed to download ${filename}: ${error.response?.data?.detail || error.message}`);
    }
  };

  // Handle file deletion
  const handleDelete = async (filename) => {
    if (!window.confirm(`Are you sure you want to delete ${filename}?`)) {
      return;
    }

    try {
      await axios.delete(`/files/${filename}`);
      toast.success(`Deleted ${filename}`);
      loadFiles();
    } catch (error) {
      toast.error(`Failed to delete ${filename}: ${error.response?.data?.detail || error.message}`);
    }
  };

  // Handle file rename
  const handleRename = async (filename, newName) => {
    try {
      await axios.put(`/files/${filename}/rename`, { new_name: newName });
      toast.success(`Renamed ${filename} to ${newName}`);
      loadFiles();
    } catch (error) {
      toast.error(`Failed to rename ${filename}: ${error.response?.data?.detail || error.message}`);
    }
  };

  // Handle view details
  const handleViewDetails = async (filename) => {
    try {
      const response = await axios.get(`/files/${filename}/details`);
      setSelectedFile({ ...response.data, name: filename });
      setDetailsModalOpen(true);
    } catch (error) {
      toast.error(`Failed to get file details: ${error.response?.data?.detail || error.message}`);
    }
  };

  // Handle directory navigation
  const handleNavigate = (dirname) => {
    if (currentPath === '/') {
      setCurrentPath(dirname);
    } else {
      setCurrentPath(`${currentPath}/${dirname}`);
    }
  };

  // Handle breadcrumb navigation
  const handleBreadcrumbClick = (index) => {
    const pathParts = currentPath.split('/').filter(p => p);
    if (index === -1) {
      setCurrentPath('/');
    } else {
      setCurrentPath(pathParts.slice(0, index + 1).join('/'));
    }
  };

  // Filter files based on search
  const filteredFiles = files.filter(file => 
    file.name.toLowerCase().includes(searchTerm.toLowerCase())
  );

  // Generate breadcrumbs
  const breadcrumbs = currentPath === '/' 
    ? ['Root'] 
    : ['Root', ...currentPath.split('/').filter(p => p)];

  return (
    <div className="App">
      <Toaster position="top-right" />
      
      {/* Header */}
      <header className="app-header">
        <div className="header-content">
          <div className="header-title">
            <FiHardDrive className="logo-icon" />
            <h1>MooseFS File Manager</h1>
          </div>
          
          {/* MFS Stats */}
          {mfsStats && !mfsStats.error && (
            <div className="mfs-stats">
              <span>Size: {mfsStats.size}</span>
              <span>Used: {mfsStats.used} ({mfsStats.use_percent})</span>
              <span>Available: {mfsStats.available}</span>
            </div>
          )}
        </div>
      </header>

      {/* Toolbar */}
      <div className="toolbar">
        <div className="toolbar-left">
          {/* Breadcrumbs */}
          <div className="breadcrumbs">
            {breadcrumbs.map((crumb, index) => (
              <React.Fragment key={index}>
                <button
                  className="breadcrumb-item"
                  onClick={() => handleBreadcrumbClick(index - 1)}
                >
                  {index === 0 && <FiFolder className="breadcrumb-icon" />}
                  {crumb}
                </button>
                {index < breadcrumbs.length - 1 && <span className="breadcrumb-separator">/</span>}
              </React.Fragment>
            ))}
          </div>
        </div>

        <div className="toolbar-right">
          <input
            type="text"
            className="search-input"
            placeholder="Search files..."
            value={searchTerm}
            onChange={(e) => setSearchTerm(e.target.value)}
          />
          
          <button
            className="btn btn-primary"
            onClick={() => setUploadModalOpen(true)}
          >
            <FiUpload /> Upload
          </button>
          
          <button
            className="btn btn-secondary"
            onClick={loadFiles}
            disabled={loading}
          >
            <FiRefreshCw className={loading ? 'spinning' : ''} /> Refresh
          </button>
        </div>
      </div>

      {/* Main Content */}
      <main className="main-content">
        {loading ? (
          <div className="loading-container">
            <div className="spinner"></div>
            <p>Loading files...</p>
          </div>
        ) : (
          <FileGrid
            files={filteredFiles}
            onDownload={handleDownload}
            onDelete={handleDelete}
            onRename={handleRename}
            onViewDetails={handleViewDetails}
            onNavigate={handleNavigate}
          />
        )}
      </main>

      {/* Modals */}
      <UploadModal
        isOpen={uploadModalOpen}
        onClose={() => setUploadModalOpen(false)}
        onUpload={handleUpload}
      />
      
      <FileDetailsModal
        isOpen={detailsModalOpen}
        onClose={() => setDetailsModalOpen(false)}
        file={selectedFile}
      />
    </div>
  );
}

export default App;
