#!/bin/bash

echo "🚀 Building and running k8s-dashboard container..."

# Change to project directory
cd /Users/debashism/Documents/projects/k8s-dashboard

# Set Docker path
DOCKER="/Applications/Docker.app/Contents/Resources/bin/docker"

# Stop and remove any existing container
echo "🛑 Stopping existing container..."
$DOCKER stop k8s-dashboard 2>/dev/null || true
$DOCKER rm k8s-dashboard 2>/dev/null || true

# Build without cache and with explicit settings
echo "🔨 Building container (this may take a moment)..."
DOCKER_BUILDKIT=0 COMPOSE_DOCKER_CLI_BUILD=0 $DOCKER build \
  --no-cache \
  --pull=false \
  --tag k8s-dashboard \
  --file Dockerfile \
  .

if [ $? -ne 0 ]; then
    echo "❌ Build failed. Trying alternative approach..."
    
    # Try with local base image
    echo "📥 Trying to use cached Python image..."
    $DOCKER build \
      --tag k8s-dashboard \
      --file Dockerfile \
      .
fi

if [ $? -ne 0 ]; then
    echo "❌ Docker build failed completely."
    echo "💡 Alternative: Try using Docker Desktop GUI:"
    echo "   1. Open Docker Desktop"
    echo "   2. Go to Images tab"
    echo "   3. Click 'Build' button"
    echo "   4. Select this folder: /Users/debashism/Documents/projects/k8s-dashboard"
    echo "   5. Tag it as: k8s-dashboard"
    exit 1
fi

echo "✅ Build successful! Starting container..."

# Run the container
$DOCKER run -d \
  --name k8s-dashboard \
  --port 5000:5000 \
  --volume $HOME/.kube:/root/.kube:ro \
  --volume /usr/local/bin/kubectl:/usr/local/bin/kubectl:ro \
  --volume /usr/local/bin/jq:/usr/local/bin/jq:ro \
  --env FLASK_ENV=development \
  --env FLASK_DEBUG=1 \
  --env PYTHONUNBUFFERED=1 \
  k8s-dashboard

if [ $? -eq 0 ]; then
    echo "🎉 Container started successfully!"
    echo "🌐 Visit: http://localhost:5000"
    echo "📊 API: http://localhost:5000/api/services"
    
    # Wait a moment and test
    sleep 5
    echo "🧪 Testing API..."
    curl -s http://localhost:5000/api/services | head -c 200
    echo ""
else
    echo "❌ Failed to start container"
    $DOCKER logs k8s-dashboard
fi