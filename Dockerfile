# Dockerfile for Kubernetes Service Dashboard
FROM python:3.10-slim

# Set environment variables to avoid credential issues
ENV DOCKER_BUILDKIT=0
ENV COMPOSE_DOCKER_CLI_BUILD=0

WORKDIR /app

# Install system dependencies including kubectl and jq
RUN apt-get update && apt-get install -y \
    curl \
    jq \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Install kubectl
RUN curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl" \
    && chmod +x kubectl \
    && mv kubectl /usr/local/bin/kubectl

# Install kubectx for cluster switching
RUN curl -LO "https://raw.githubusercontent.com/ahmetb/kubectx/master/kubectx" \
    && chmod +x kubectx \
    && mv kubectx /usr/local/bin/kubectx

# Install kubelogin for Azure AD authentication
RUN curl -LO "https://github.com/Azure/kubelogin/releases/download/v0.1.4/kubelogin-linux-amd64.zip" \
    && apt-get update && apt-get install -y unzip \
    && unzip kubelogin-linux-amd64.zip \
    && chmod +x bin/linux_amd64/kubelogin \
    && mv bin/linux_amd64/kubelogin /usr/local/bin/kubelogin \
    && rm -rf kubelogin-linux-amd64.zip bin \
    && rm -rf /var/lib/apt/lists/*

# Install Python dependencies
COPY requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt

# Copy all app code and script
COPY . .

# Make the script executable
RUN chmod +x get-build-tags.sh

# Expose Flask port
EXPOSE 5000

# Run the Flask app
CMD ["python", "app.py"]
