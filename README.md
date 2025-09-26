# Kubernetes Service Dashboard

A Flask-based web dashboard that displays running Kubernetes services with their image tags, status, and age information. This tool provides an easy-to-use interface for monitoring deployed services in your Kubernetes cluster.

## Features

- **Web Dashboard**: Clean, responsive HTML interface displaying service information in a table format
- **REST API**: JSON API endpoint for programmatic access to service data
- **Real-time Data**: Fetches live data from your connected Kubernetes cluster
- **Cluster Context**: Shows which Kubernetes cluster/context you're connected to
- **Service Details**: Displays service name, image tag, running status, and age
- **Docker Support**: Fully containerized application with Docker and Docker Compose

## Prerequisites

### For Docker Deployment (Recommended)
- Docker and Docker Compose installed
- Valid Kubernetes configuration file (`~/.kube/config`)
- Access to a Kubernetes cluster
- For Azure AKS clusters: Ensure you're authenticated via `az login` and `kubectl` context is set

### For Local Development
- Python 3.10+
- kubectl installed and configured
- jq installed (`brew install jq` on macOS)
- Flask and other Python dependencies (see `requirements.txt`)

## Quick Start with Docker

1. **Clone the repository**:
   ```bash
   git clone <repository-url>
   cd k8s-dashboard
   ```

2. **Ensure kubectl context is set**:
   ```bash
   kubectl config current-context
   kubectl get nodes  # Verify cluster access
   ```

3. **Start the application**:
   ```bash
   docker-compose up -d
   ```

4. **Access the dashboard**:
   - Web Interface: http://localhost:5000
   - API Endpoint: http://localhost:5000/api/services
   - Cluster Context API: http://localhost:5000/api/context

## Manual Setup (Without Docker)

1. **Install dependencies**:
   ```bash
   pip install -r requirements.txt
   ```

2. **Make the script executable**:
   ```bash
   chmod +x get-build-tags.sh
   ```

3. **Run the application**:
   ```bash
   python app.py
   ```

## Project Structure

```
k8s-dashboard/
├── app.py                 # Flask web application
├── get-build-tags.sh      # Shell script to fetch K8s service data
├── requirements.txt       # Python dependencies
├── Dockerfile            # Docker image configuration
├── docker-compose.yml    # Docker Compose setup
├── templates/
│   └── index.html        # Web dashboard template
└── README.md            # This file
```

## API Endpoints

### GET `/api/services`
Returns service information with cluster context:
```json
{
  "context": {
    "cluster_name": "prod-sc-us-k8s"
  },
  "services": [
    {
      "service": "nginx",
      "tag": "1.29.0",
      "status": "Running",
      "age": "5h"
    }
  ]
}
```

### GET `/api/context`
Returns current kubectl context information:
```json
{
  "cluster_name": "prod-sc-us-k8s"
}
```

### GET `/`
Serves the web dashboard interface.

## Configuration

### Namespace Configuration
By default, the application fetches services from the `default` namespace. To change this:

1. Edit `get-build-tags.sh`
2. Modify line with `kubectl get pods -n default` to use your desired namespace
3. Rebuild the Docker image: `docker-compose build --no-cache`

### Cluster Authentication

#### For Azure AKS Clusters:
The application supports Azure AD authentication. Ensure you're logged in:
```bash
az login
kubectl config use-context <your-aks-context>
```

#### For Other Cloud Providers:
Ensure your `~/.kube/config` file contains valid authentication tokens for your cluster.

## Troubleshooting

### Common Issues

1. **"Cannot connect to Kubernetes cluster"**:
   - Verify kubectl context: `kubectl config current-context`
   - Test cluster access: `kubectl get nodes`
   - Check if you're authenticated to your cloud provider

2. **"Site cannot be reached" (Network Access)**:
   - The application binds to `0.0.0.0:5000` and should be accessible from other machines
   - Check if Docker is properly exposing port 5000
   - Verify firewall settings on your host machine

3. **"kubectl not found" or "jq not found"**:
   - These tools are installed automatically in the Docker image
   - For local development, install manually:
     - kubectl: https://kubernetes.io/docs/tasks/tools/
     - jq: `brew install jq` (macOS) or `apt-get install jq` (Ubuntu)

4. **Permission Errors**:
   - Ensure your kubectl context has sufficient permissions to list pods in the target namespace
   - For RBAC-enabled clusters, you may need appropriate roles assigned

### Debug Mode

To enable detailed logging, the application runs in debug mode by default. Check Docker logs:
```bash
docker-compose logs k8s-dashboard
```

## Development

### Local Development Setup
```bash
# Create virtual environment
python -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate

# Install dependencies
pip install -r requirements.txt

# Run in development mode
export FLASK_ENV=development
python app.py
```

### Building Custom Docker Image
```bash
docker build -t k8s-dashboard .
docker run -p 5000:5000 -v ~/.kube:/root/.kube k8s-dashboard
```

## Security Considerations

- The application mounts your kubectl configuration (`~/.kube/config`) into the container
- Ensure your kubeconfig doesn't contain sensitive information if sharing the container
- For production use, consider using service accounts instead of personal kubectl configs
- The application runs with debug mode enabled; disable for production deployments

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test with your Kubernetes cluster
5. Submit a pull request

## License

[Specify your license here]

## Support

For issues and questions, please create an issue in the GitHub repository.
