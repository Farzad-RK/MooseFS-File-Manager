# MooseFS File Manager - Quick Start Guide

## 🚀 Quick Start

1. **Navigate to the project directory:**
   ```bash
   cd mfs-file-manager
   ```

2. **Run the startup script:**
   ```bash
   ./start.sh
   ```
   Select option 1 for first-time setup.

3. **Access the application:**
   - 🌐 Frontend: http://localhost:3000
   - 📚 API Docs: http://localhost:8000/docs

## 🏗️ Alternative: Manual Docker Commands

```bash
# Build and start
docker-compose up --build -d

# Stop services
docker-compose down

# View logs
docker-compose logs -f
```

## 📁 Project Structure

```
mfs-file-manager/
├── backend/            # FastAPI backend
│   ├── app/           # Application code
│   │   ├── main.py    # Main FastAPI app
│   │   ├── routes.py  # API routes
│   │   ├── models.py  # Data models
│   │   └── mfs_utils.py # MooseFS utilities
│   ├── requirements.txt
│   └── Dockerfile
├── frontend/          # React frontend
│   ├── src/          # React source code
│   │   ├── App.js    # Main React component
│   │   └── components/ # UI components
│   ├── public/
│   ├── package.json
│   └── Dockerfile
├── docker-compose.yml # Docker orchestration
├── .env              # Environment variables
├── start.sh          # Startup script
└── README.md         # Documentation
```

## ⚙️ Configuration

Edit `.env` file to change:
- `MFS_MOUNT_PATH`: Your MooseFS mount path (default: `/mnt/mfs`)

## 🎯 Features

- ✅ File upload/download
- ✅ File rename/delete
- ✅ MooseFS replica information
- ✅ Grid view with search
- ✅ Responsive design
- ✅ Docker deployment

## 🔧 Troubleshooting

1. **Port conflicts:** Change ports in `docker-compose.yml`
2. **Permission issues:** Ensure Docker can access `/mnt/mfs`
3. **MooseFS not mounted:** Mount MooseFS before starting

## 📝 Development

For development without Docker:

**Backend:**
```bash
cd backend
pip install -r requirements.txt
uvicorn app.main:app --reload
```

**Frontend:**
```bash
cd frontend
npm install
npm start
```

## 🛠️ Tech Stack

- **Backend:** FastAPI, Python 3.11
- **Frontend:** React 18, React Icons, Axios
- **Deployment:** Docker, Docker Compose
- **File System:** MooseFS v4

