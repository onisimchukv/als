#!/bin/bash
# ASL - Service Management Functions
# Handles llama.cpp systemd integration and service management

set -euo pipefail

# Source parent scripts
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/asl.sh"
source "${SCRIPT_DIR}/setup/setup_functions.sh"

# Service configuration
LLAMA_CPP_SERVICE_NAME="asl-llama-cpp"
LLAMA_CPP_CONFIG_DIR="${HOME}/.config/llama-cpp"
LLAMA_CPP_LOG_DIR="${HOME}/.local/share/llama-cpp/logs"
LLAMA_CPP_DATA_DIR="${HOME}/.local/share/llama-cpp/models"
LLAMA_CPP_CONFIG_FILE="${LLAMA_CPP_CONFIG_DIR}/config.json"

# Service variables
SERVICE_ENABLED=false
SERVICE_RUNNING=false

# Initialize service directories
init_service_dirs() {
    log_setup "INFO" "Initializing service directories..."
    
    # Create config directory
    mkdir -p "$LLAMA_CPP_CONFIG_DIR"
    chmod 700 "$LLAMA_CPP_CONFIG_DIR"
    
    # Create log directory
    mkdir -p "$LLAMA_CPP_LOG_DIR"
    chmod 700 "$LLAMA_CPP_LOG_DIR"
    
    # Create data directory
    mkdir -p "$LLAMA_CPP_DATA_DIR"
    chmod 700 "$LLAMA_CPP_DATA_DIR"
    
    print_success "Service directories initialized"
}

# Create llama.cpp systemd service
create_systemd_service() {
    log_setup "INFO" "Creating llama.cpp systemd service..."
    print_progress "Creating systemd service"
    
    # Check if systemd is available
    if ! command -v systemctl &>/dev/null; then
        log_setup "WARN" "Systemd not available, skipping systemd service creation"
        return 0
    fi
    
    # Check if llama-server is installed
    if ! command -v llama-server &>/dev/null; then
        log_setup "ERROR" "llama-server not found, cannot create service"
        return 1
    fi
    
    # Create service file
    cat > /etc/systemd/system/${LLAMA_CPP_SERVICE_NAME}.service << 'EOF'
[Unit]
Description=ASL Llama.cpp Server
Documentation=https://github.com/ggerganov/llama.cpp
After=network.target

[Service]
Type=simple
User=ubuntu
Group=ubuntu
WorkingDirectory=/home/ubuntu/.config/llama-cpp
ExecStart=/usr/local/bin/llama-server --model /home/ubuntu/.local/share/llama-cpp/models/gguf-model.gguf -c 2048 --n-prompt 128 --n-batch 512 --n-ctx 4096 --n-parallel 8 --port 8080
Restart=on-failure
RestartSec=10
LimitNOFILE=65536
TimeoutStartSec=0

[Install]
WantedBy=multi-user.target
EOF
    
    # Reload systemd to pick up new service
    systemctl daemon-reload
    
    # Enable service
    systemctl enable "${LLAMA_CPP_SERVICE_NAME}.service"
    
    print_success "Systemd service created and enabled"
}

# Start the service
start_service() {
    log_setup "INFO" "Starting llama.cpp service..."
    print_progress "Starting service"
    
    # Check if systemd is available
    if ! command -v systemctl &>/dev/null; then
        log_setup "ERROR" "Systemd not available"
        return 1
    fi
    
    # Start the service
    systemctl start "${LLAMA_CPP_SERVICE_NAME}.service"
    
    # Wait for service to start
    sleep 5
    
    # Check if service is running
    if systemctl is-active "${LLAMA_CPP_SERVICE_NAME}.service" &>/dev/null; then
        SERVICE_RUNNING=true
        print_success "Service started successfully"
        return 0
    else
        log_setup "ERROR" "Failed to start service"
        return 1
    fi
}

# Stop the service
stop_service() {
    log_setup "INFO" "Stopping llama.cpp service..."
    print_progress "Stopping service"
    
    # Check if systemd is available
    if ! command -v systemctl &>/dev/null; then
        log_setup "WARN" "Systemd not available"
        return 0
    fi
    
    # Stop the service
    systemctl stop "${LLAMA_CPP_SERVICE_NAME}.service"
    
    SERVICE_RUNNING=false
    print_success "Service stopped"
}

# Restart the service
restart_service() {
    log_setup "INFO" "Restarting llama.cpp service..."
    print_progress "Restarting service"
    
    # Check if systemd is available
    if ! command -v systemctl &>/dev/null; then
        log_setup "WARN" "Systemd not available"
        return 0
    fi
    
    # Restart the service
    systemctl restart "${LLAMA_CPP_SERVICE_NAME}.service"
    
    # Wait for service to start
    sleep 5
    
    # Check if service is running
    if systemctl is-active "${LLAMA_CPP_SERVICE_NAME}.service" &>/dev/null; then
        print_success "Service restarted successfully"
        return 0
    else
        log_setup "ERROR" "Failed to restart service"
        return 1
    fi
}

# Check service status
check_service_status() {
    log_setup "INFO" "Checking llama.cpp service status..."
    
    # Check if systemd is available
    if ! command -v systemctl &>/dev/null; then
        log_setup "WARN" "Systemd not available"
        return 1
    fi
    
    # Check if service is enabled
    if systemctl is-enabled "${LLAMA_CPP_SERVICE_NAME}.service" &>/dev/null; then
        print_success "Service is enabled"
    else
        log_setup "WARN" "Service is not enabled"
    fi
    
    # Check if service is running
    if systemctl is-active "${LLAMA_CPP_SERVICE_NAME}.service" &>/dev/null; then
        print_success "Service is running"
        SERVICE_RUNNING=true
    else
        log_setup "WARN" "Service is not running"
        SERVICE_RUNNING=false
    fi
}

# Disable the service
disable_service() {
    log_setup "INFO" "Disabling llama.cpp service..."
    print_progress "Disabling service"
    
    # Check if systemd is available
    if ! command -v systemctl &>/dev/null; then
        log_setup "WARN" "Systemd not available"
        return 0
    fi
    
    # Disable the service
    systemctl disable "${LLAMA_CPP_SERVICE_NAME}.service"
    
    SERVICE_ENABLED=false
    print_success "Service disabled"
}

# Get service logs
get_service_logs() {
    log_setup "INFO" "Getting llama.cpp service logs..."
    
    # Check if systemd is available
    if ! command -v systemctl &>/dev/null; then
        log_setup "ERROR" "Systemd not available"
        return 1
    fi
    
    # Get recent logs (last 100 lines)
    journalctl -u "${LLAMA_CPP_SERVICE_NAME}.service" -n 100 --no-pager
}

# List all service functions
list_service_functions() {
    cat << 'EOF'
Available service functions:
- init_service_dirs: Initialize service directories
- create_systemd_service: Create llama.cpp systemd service
- start_service: Start the llama.cpp service
- stop_service: Stop the llama.cpp service
- restart_service: Restart the llama.cpp service
- check_service_status: Check service status
- disable_service: Disable the service
- get_service_logs: Get service logs
EOF
}

# Main function to handle service-related commands
asl_service() {
    local command="${1:-}"
    shift || true
    
    case "$command" in
        init)
            init_service_dirs
            ;;
        create)
            create_systemd_service
            ;;
        start)
            start_service
            ;;
        stop)
            stop_service
            ;;
        restart)
            restart_service
            ;;
        status)
            check_service_status
            ;;
        disable)
            disable_service
            ;;
        logs)
            get_service_logs
            ;;
        list)
            list_service_functions
            ;;
        *)
            log_setup "ERROR" "Unknown service command: $command"
            list_service_functions
            return 1
            ;;
    esac
}
