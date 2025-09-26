#!/bin/bash

echo "🔄 Attempting to restart k8s-dashboard container..."

# Try to find and kill the process on port 5000
echo "📍 Checking what's running on port 5000..."
PID=$(lsof -ti:5000 2>/dev/null)
if [ ! -z "$PID" ]; then
    echo "🛑 Killing process $PID on port 5000..."
    kill $PID
    sleep 2
fi

# Check if Docker commands are available
if command -v docker &> /dev/null; then
    echo "🐳 Using Docker CLI..."
    
    # Stop and remove the container
    docker stop k8s-dashboard 2>/dev/null || true
    docker rm k8s-dashboard 2>/dev/null || true
    
    # Rebuild and run
    docker compose build --no-cache
    docker compose up -d
    
    echo "✅ Container restarted with Docker CLI"
    
elif command -v docker-compose &> /dev/null; then
    echo "🐳 Using docker-compose..."
    
    docker-compose down
    docker-compose build --no-cache
    docker-compose up -d
    
    echo "✅ Container restarted with docker-compose"
    
else
    echo "❌ Docker CLI not available in terminal"
    echo "📋 Manual steps needed:"
    echo "   1. Open Docker Desktop"
    echo "   2. Go to Containers tab"
    echo "   3. Stop the 'k8s-dashboard' container"
    echo "   4. Delete the 'k8s-dashboard' container"
    echo "   5. Go to Images tab and delete the 'k8s-dashboard' image"
    echo "   6. In terminal, run: cd /Users/debashism/Documents/projects/k8s-dashboard"
    echo "   7. Then run from Docker Desktop: File > New Compose Project > Select this folder"
    echo ""
    echo "🔍 Alternative: Try running 'open -a Docker' to ensure Docker Desktop is running"
    exit 1
fi

# Wait a moment for container to start
sleep 5

# Test the API
echo "🧪 Testing API..."
curl -s http://localhost:5000/api/services | head -c 200
echo ""

echo "🎉 Done! Visit http://localhost:5000 in your browser"