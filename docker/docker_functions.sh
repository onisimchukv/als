#!/bin/bash
# ASL - Docker Configuration Functions
# Handles Docker setup and configuration

set -euo pipefail

# Source parent scripts
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/asl.sh"
source "${SCRIPT_DIR}/setup/setup_functions.sh"

# Docker configuration variables
DOCKER_ENABLED=false
DOCKER_COMPOSE_ENABLED=false
CONTAINERD_ENABLED=false

# Configure Docker
configure_docker() {
    log_setup "INFO" "Configuring Docker..."
    print_progress "Setting up Docker"
    
    # Check if Docker is already installed
    if command -v docker &>/dev/null; then
        log_setup "INFO" "Docker is already installed"
        DOCKER_ENABLED=true
    else
        install_docker_tools
        DOCKER_ENABLED=true
    fi
    
    # Enable Docker service
    if [ "$DOCKER_ENABLED" = true ]; then
        service docker start 2>/dev/null || systemctl start docker 2>/dev/null || true
        enable_service docker 2>/dev/null || systemctl enable docker 2>/dev/null || true
    fi
    
    # Configure Docker daemon
    configure_docker_daemon
}

# Configure Docker daemon
configure_docker_daemon() {
    log_setup "INFO" "Configuring Docker daemon..."
    
    # Create Docker config directory
    mkdir -p ~/.docker/config.json
    
    # Add Docker repository for newer versions
    case "$DISTRO" in
        ubuntu|debian)
            mkdir -p /etc/apt/keyrings
            curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
            echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null
            apt-get update
            apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
            ;;
        fedora)
            dnf install -y docker docker-compose
            ;;
        arch)
            pacman -Syu --noconfirm docker docker-compose
            ;;
        *)
            log_setup "WARN" "Docker configuration not supported for $DISTRO"
            return
            ;;
    esac
    
    # Configure Docker daemon settings
    if [ ! -f /etc/docker/daemon.json ]; then
        cat > /etc/docker/daemon.json << 'EOF'
{
  "log-driver": "json-file",
  "log-opts": {
    "max-size": "100m",
    "max-file": "3"
  },
  "default-runtime": "runc",
  "runtimes": {
    "runc": {
      "path": "runc"
    }
  }
}
EOF
        systemctl restart docker 2>/dev/null || true
    fi
    
    print_success "Docker daemon configured successfully"
}

# Install Docker Compose
install_docker_compose() {
    log_setup "INFO" "Installing Docker Compose..."
    print_progress "Installing Docker Compose"
    
    case "$DISTRO" in
        ubuntu|debian)
            if ! command -v docker-compose &>/dev/null; then
                apt-get install -y docker-compose
            fi
            ;;
        fedora)
            dnf install -y docker-compose
            ;;
        arch)
            pacman -Syu --noconfirm docker-compose
            ;;
        *)
            log_setup "WARN" "Docker Compose installation not supported for $DISTRO"
            return
            ;;
    esac
    
    DOCKER_COMPOSE_ENABLED=true
    print_success "Docker Compose installed successfully"
}

# Configure Containerd
configure_containerd() {
    log_setup "INFO" "Configuring Containerd..."
    print_progress "Setting up Containerd"
    
    # Install Containerd if not present
    if ! command -v containerd &>/dev/null; then
        install_docker_tools
    fi
    
    CONTAINERD_ENABLED=true
    
    # Configure Containerd
    if [ ! -f /etc/containerd/config.toml ]; then
        mkdir -p /etc/containerd
        containerd config default > /etc/containerd/config.toml
    fi
    
    # Restart Containerd
    systemctl restart containerd 2>/dev/null || true
    
    print_success "Containerd configured successfully"
}

# Configure Buildah
configure_buildah() {
    log_setup "INFO" "Configuring Buildah..."
    print_progress "Setting up Buildah"
    
    # Install Buildah if not present
    if ! command -v buildah &>/dev/null; then
        install_docker_tools
    fi
    
    # Configure Buildah
    mkdir -p ~/.config/buildah
    echo "[containers]" > ~/.config/buildah/containers.conf
    echo "  containers = [\"/var/lib/containers\"]" >> ~/.config/buildah/containers.conf
    
    print_success "Buildah configured successfully"
}

# Configure Skopeo
configure_skopeo() {
    log_setup "INFO" "Configuring Skopeo..."
    print_progress "Setting up Skopeo"
    
    # Install Skopeo if not present
    if ! command -v skopeo &>/dev/null; then
        install_docker_tools
    fi
    
    print_success "Skopeo configured successfully"
}

# Configure CRUN
configure_crun() {
    log_setup "INFO" "Configuring CRUN..."
    print_progress "Setting up CRUN"
    
    # Install CRUN if not present
    if ! command -v crun &>/dev/null; then
        install_docker_tools
    fi
    
    print_success "CRUN configured successfully"
}

# Validate Docker installation
validate_docker() {
    log_setup "INFO" "Validating Docker installation..."
    
    local errors=0
    
    if [ "$DOCKER_ENABLED" = false ]; then
        log_setup "ERROR" "Docker is not installed"
        ((errors++))
    fi
    
    if [ "$DOCKER_COMPOSE_ENABLED" = false ]; then
        log_setup "ERROR" "Docker Compose is not installed"
        ((errors++))
    fi
    
    if [ $errors -eq 0 ]; then
        print_success "Docker installation validated"
        return 0
    else
        log_setup "ERROR" "Docker installation validation failed with $errors errors"
        return 1
    fi
}

# Main Docker setup function
main_docker_setup() {
    log_setup "INFO" "Starting Docker setup..."
    
    configure_docker
    install_docker_compose
    configure_containerd
    configure_buildah
    configure_skopeo
    configure_crun
    
    validate_docker
    
    print_success "Docker setup completed successfully!"
}
