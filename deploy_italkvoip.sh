#!/bin/bash

echo "========================================="
echo "iTalkVoIP PBX - Automated Deployment"
echo "========================================="
echo ""

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
   echo "Please run as root (use: sudo bash deploy_italkvoip.sh)"
   exit 1
fi

# Detect OS
if [ -f /etc/os-release ]; then
    . /etc/os-release
    OS=$ID
else
    echo "Cannot detect OS"
    exit 1
fi

echo "Detected OS: $OS"
echo ""

# Install Docker if not installed
if ! command -v docker &> /dev/null; then
    echo "Docker not found. Installing Docker..."
    
    if [ "$OS" = "ubuntu" ] || [ "$OS" = "debian" ]; then
        apt-get update
        apt-get install -y ca-certificates curl
        install -m 0755 -d /etc/apt/keyrings
        curl -fsSL https://download.docker.com/linux/$OS/gpg -o /etc/apt/keyrings/docker.asc
        chmod a+r /etc/apt/keyrings/docker.asc
        
        echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/$OS $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null
        
        apt-get update
        apt-get install -y docker-ce docker-ce-cli containerd.io
        
    elif [ "$OS" = "centos" ] || [ "$OS" = "rhel" ]; then
        yum install -y yum-utils
        yum-config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo
        yum install -y docker-ce docker-ce-cli containerd.io
    else
        echo "Unsupported OS. Please install Docker manually."
        exit 1
    fi
    
    echo "Docker installed successfully!"
else
    echo "Docker is already installed."
fi

# Start Docker service
echo ""
echo "Starting Docker service..."
systemctl start docker
systemctl enable docker

# Stop and remove existing container if it exists
if docker ps -a | grep -q italkvoip; then
    echo ""
    echo "Stopping existing iTalkVoIP container..."
    docker stop italkvoip
    docker rm italkvoip
fi

# Pull the latest image
echo ""
echo "Pulling iTalkVoIP image from Docker Hub..."
docker pull linktcom/italkvoip:latest

# Run the container
echo ""
echo "Starting iTalkVoIP PBX system..."
docker run -dit \
    --name italkvoip \
    --restart unless-stopped \
    -p 80:80 \
    -p 443:443 \
    -p 5060:5060/udp \
    -p 5080:5080 \
    linktcom/italkvoip:latest \
    /usr/local/bin/start-italkvoip.sh

# Wait for services to start
echo ""
echo "Waiting for services to start (20 seconds)..."
sleep 20

# Get server IP
SERVER_IP=$(hostname -I | awk '{print $1}')

echo ""
echo "========================================="
echo "iTalkVoIP PBX deployed successfully!"
echo "========================================="
echo ""
echo "Access your PBX at:"
echo "  http://$SERVER_IP"
echo "  or http://localhost (if accessing from this server)"
echo ""
echo "Login credentials:"
echo "  Username: admin@127.0.0.1"
echo "  Password: iTalkVoIP2025"
echo ""
echo "To check status: docker ps"
echo "To view logs: docker logs italkvoip"
echo "To stop: docker stop italkvoip"
echo "To start: docker start italkvoip"
echo "========================================="