#!/bin/bash

# MooseFS File Manager - Startup Script
# This script helps set up and run the MooseFS File Manager

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Function to print colored output
print_color() {
    printf "${2}${1}${NC}\n"
}

# Function to check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

print_color "MooseFS File Manager - Setup & Startup Script" "$GREEN"
echo "============================================="

# Check prerequisites
print_color "\nChecking prerequisites..." "$YELLOW"

if ! command_exists docker; then
    print_color "Error: Docker is not installed. Please install Docker first." "$RED"
    exit 1
fi

if ! command_exists docker-compose; then
    print_color "Error: Docker Compose is not installed. Please install Docker Compose first." "$RED"
    exit 1
fi

print_color "✓ Docker and Docker Compose are installed" "$GREEN"

# Check if MooseFS mount exists
if [ ! -d "/mnt/mfs" ]; then
    print_color "\nWarning: /mnt/mfs directory does not exist." "$YELLOW"
    read -p "Do you want to create it? (y/n): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        sudo mkdir -p /mnt/mfs
        print_color "Created /mnt/mfs directory" "$GREEN"
    else
        read -p "Enter your MooseFS mount path: " MFS_PATH
        if [ ! -d "$MFS_PATH" ]; then
            print_color "Error: Path $MFS_PATH does not exist." "$RED"
            exit 1
        fi
        echo "MFS_MOUNT_PATH=$MFS_PATH" > .env
        print_color "Updated .env with MFS_MOUNT_PATH=$MFS_PATH" "$GREEN"
    fi
else
    print_color "✓ MooseFS mount directory exists at /mnt/mfs" "$GREEN"
fi

# Check if .env file exists
if [ ! -f .env ]; then
    print_color "\nCreating .env file with default settings..." "$YELLOW"
    echo "MFS_MOUNT_PATH=/mnt/mfs" > .env
    print_color "✓ Created .env file" "$GREEN"
fi

# Menu options
print_color "\n=============================================" "$GREEN"
print_color "Please select an option:" "$YELLOW"
echo "1) Build and start services (first time setup)"
echo "2) Start existing services"
echo "3) Stop services"
echo "4) Restart services"
echo "5) View logs"
echo "6) Rebuild services"
echo "7) Remove services and volumes"
echo "8) Exit"

read -p "Enter your choice (1-8): " choice

case $choice in
    1)
        print_color "\nBuilding and starting services..." "$YELLOW"
        docker-compose up --build -d
        print_color "\n✓ Services are running!" "$GREEN"
        print_color "Frontend: http://localhost:3000" "$GREEN"
        print_color "Backend API: http://localhost:8000/docs" "$GREEN"
        ;;
    2)
        print_color "\nStarting services..." "$YELLOW"
        docker-compose up -d
        print_color "\n✓ Services are running!" "$GREEN"
        print_color "Frontend: http://localhost:3000" "$GREEN"
        print_color "Backend API: http://localhost:8000/docs" "$GREEN"
        ;;
    3)
        print_color "\nStopping services..." "$YELLOW"
        docker-compose down
        print_color "✓ Services stopped" "$GREEN"
        ;;
    4)
        print_color "\nRestarting services..." "$YELLOW"
        docker-compose restart
        print_color "✓ Services restarted" "$GREEN"
        ;;
    5)
        print_color "\nShowing logs (Ctrl+C to exit)..." "$YELLOW"
        docker-compose logs -f
        ;;
    6)
        print_color "\nRebuilding services..." "$YELLOW"
        docker-compose down
        docker-compose build --no-cache
        docker-compose up -d
        print_color "\n✓ Services rebuilt and running!" "$GREEN"
        print_color "Frontend: http://localhost:3000" "$GREEN"
        print_color "Backend API: http://localhost:8000/docs" "$GREEN"
        ;;
    7)
        print_color "\nWarning: This will remove all containers and volumes!" "$RED"
        read -p "Are you sure? (y/n): " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            docker-compose down -v
            print_color "✓ Services and volumes removed" "$GREEN"
        else
            print_color "Operation cancelled" "$YELLOW"
        fi
        ;;
    8)
        print_color "\nExiting..." "$GREEN"
        exit 0
        ;;
    *)
        print_color "\nInvalid option. Please run the script again." "$RED"
        exit 1
        ;;
esac

# Health check
if [ "$choice" -eq 1 ] || [ "$choice" -eq 2 ] || [ "$choice" -eq 4 ] || [ "$choice" -eq 6 ]; then
    print_color "\nPerforming health check..." "$YELLOW"
    sleep 5
    
    if curl -s http://localhost:8000/health > /dev/null; then
        print_color "✓ Backend is healthy" "$GREEN"
    else
        print_color "⚠ Backend health check failed. Check logs with: docker-compose logs backend" "$YELLOW"
    fi
    
    if curl -s http://localhost:3000 > /dev/null; then
        print_color "✓ Frontend is healthy" "$GREEN"
    else
        print_color "⚠ Frontend health check failed. Check logs with: docker-compose logs frontend" "$YELLOW"
    fi
fi