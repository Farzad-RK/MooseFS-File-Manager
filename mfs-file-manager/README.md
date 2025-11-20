# MooseFS File Manager

A web-based file manager for MooseFS with FastAPI backend and React frontend, deployed using Docker Compose.

## Features

- 📤 Upload files to MooseFS
- 📥 Download files from MooseFS
- 🗑️ Delete files
- ✏️ Rename files
- 📊 View MooseFS file details (replica information)
- 🎨 Modern grid-based UI with responsive design

## Architecture

```
┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐
│   React.js      │────▶│    FastAPI      │────▶│    MooseFS      │
│   Frontend      │     │    Backend      │     │   /mnt/mfs      │
│   (Port 3000)   │     │   (Port 8000)   │     │                 │
└─────────────────┘     └─────────────────┘     └─────────────────┘
```

## Prerequisites

- Docker and Docker Compose installed
- MooseFS mounted at `/mnt/mfs` on the host machine
- MooseFS client tools installed on the host

## Quick Start

1. Clone or download this project:
```bash
cd mfs-file-manager
```

2. Create a `.env` file in the root directory:
```bash
echo "MFS_MOUNT_PATH=/mnt/mfs" > .env
```

3. Build and start the services:
```bash
docker-compose up --build
```

4. Access the application:
   - Frontend: http://localhost:3000
   - Backend API docs: http://localhost:8000/docs

## Project Structure

```
mfs-file-manager/
├── backend/
│   ├── app/
│   │   ├── __init__.py
│   │   ├── main.py
│   │   ├── models.py
│   │   ├── routes.py
│   │   └── mfs_utils.py
│   ├── requirements.txt
│   └── Dockerfile
├── frontend/
│   ├── src/
│   │   ├── App.js
│   │   ├── App.css
│   │   ├── index.js
│   │   ├── index.css
│   │   └── components/
│   │       ├── FileGrid.js
│   │       ├── FileCard.js
│   │       ├── UploadModal.js
│   │       └── FileDetailsModal.js
│   ├── public/
│   │   └── index.html
│   ├── package.json
│   └── Dockerfile
├── docker-compose.yml
├── .env
└── README.md
```

## Configuration

### Environment Variables

Edit the `.env` file to configure:

- `MFS_MOUNT_PATH`: Path where MooseFS is mounted (default: `/mnt/mfs`)

### Docker Compose Configuration

The `docker-compose.yml` file defines:
- **backend**: FastAPI service on port 8000
- **frontend**: React service on port 3000
- Both services mount the MooseFS directory as a volume

## API Endpoints

- `GET /api/files` - List all files
- `POST /api/files/upload` - Upload a file
- `GET /api/files/{filename}/download` - Download a file
- `DELETE /api/files/{filename}` - Delete a file
- `PUT /api/files/{filename}/rename` - Rename a file
- `GET /api/files/{filename}/details` - Get MooseFS file details

## Development

### Backend Development

```bash
cd backend
pip install -r requirements.txt
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

### Frontend Development

```bash
cd frontend
npm install
npm start
```

## Troubleshooting

### MooseFS Mount Issues
- Ensure MooseFS is properly mounted at `/mnt/mfs`
- Check permissions: `ls -la /mnt/mfs`

### MooseFS Client Tools Not Found
- Install mfscli tools: `apt-get install moosefs-client`
- Ensure `mfsfileinfo` command is available

### Container Permission Issues
- The backend container runs with appropriate permissions to access MooseFS
- If issues persist, check Docker volume mount permissions

## Security Notes

- This is a development setup. For production:
  - Add authentication/authorization
  - Use HTTPS
  - Implement rate limiting
  - Add input validation and sanitization
  - Use environment-specific configurations

