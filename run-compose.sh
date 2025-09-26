#!/bin/bash

echo "🚀 Starting k8s-dashboard with Docker Compose..."

cd /Users/debashism/Documents/projects/k8s-dashboard

# Set Docker path
DOCKER="/Applications/Docker.app/Contents/Resources/bin/docker"

echo "🛑 Stopping any existing containers..."
$DOCKER compose down 2>/dev/null || true

echo "🔨 Attempting to build and run..."

# Method 1: Try direct compose up (will build if needed)
if $DOCKER compose up -d 2>/dev/null; then
    echo "✅ Success! Container is running."
    sleep 5
    echo "🧪 Testing API..."
    curl -s http://localhost:5000/api/services | head -c 200
    echo ""
    echo "🌐 Visit: http://localhost:5000"
    echo "📊 API: http://localhost:5000/api/services"
else
    echo "❌ Docker compose failed due to credential issues."
    echo ""
    echo "🎯 SOLUTION: Use Docker Desktop GUI"
    echo ""
    echo "📋 Steps:"
    echo "1. Open Docker Desktop (it should already be running)"
    echo "2. Click the '+' button or 'Create'"
    echo "3. Select 'Create a Compose app' or 'Import from Compose file'"
    echo "4. Browse to this folder: $(pwd)"
    echo "5. Select the docker-compose.yml file"
    echo "6. Name it: k8s-dashboard"
    echo "7. Click 'Create' or 'Run'"
    echo ""
    echo "🔍 Alternative: In Docker Desktop > Images tab > Click 'Build an image'"
    echo "   - Select this folder: $(pwd)"
    echo "   - Tag as: k8s-dashboard"
    echo "   - Then manually run with the volumes and ports as shown in docker-compose.yml"
    echo ""
    echo "🌐 Once running, visit: http://localhost:5000"
fi