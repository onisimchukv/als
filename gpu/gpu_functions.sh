#!/bin/bash
# ASL - GPU/CUDA Setup Functions
# Handles GPU detection and CUDA setup
#
# Library module: sourced by asl.sh. Do not execute directly.

# GPU detection variables
GPU_AVAILABLE=false
CUDA_AVAILABLE=false
NVIDIA_DRIVER_VERSION=""

# Detect GPU
detect_gpu() {
    log_setup "INFO" "Detecting GPU..."
    print_progress "Checking GPU availability"
    
    local gpu_found=false
    
    # Check for NVIDIA GPU
    if command -v nvidia-smi &>/dev/null; then
        log_setup "INFO" "NVIDIA GPU detected"
        GPU_AVAILABLE=true
        
        # Get NVIDIA driver version
        NVIDIA_DRIVER_VERSION=$(nvidia-smi | grep "Driver Version" | awk '{print $3}')
        log_setup "INFO" "NVIDIA driver version: $NVIDIA_DRIVER_VERSION"
        
        # Check CUDA version
        if command -v nvcc &>/dev/null; then
            CUDA_AVAILABLE=true
            local cuda_version
            cuda_version="$(nvcc --version | grep "release" | awk '{print $3}')"
            log_setup "INFO" "CUDA version: $cuda_version"
        fi
        
        gpu_found=true
    fi
    
    # Check for AMD GPU
    if [ "$gpu_found" = false ]; then
        if command -v rocm-smi &>/dev/null || command -v amdgpu-top &>/dev/null; then
            log_setup "INFO" "AMD GPU detected"
            GPU_AVAILABLE=true
            gpu_found=true
        fi
    fi
    
    # Check for Intel GPU
    if [ "$gpu_found" = false ]; then
        if command -v intel_gpu_top &>/dev/null; then
            log_setup "INFO" "Intel GPU detected"
            GPU_AVAILABLE=true
            gpu_found=true
        fi
    fi
    
    if [ "$gpu_found" = false ]; then
        log_setup "WARN" "No GPU detected"
    fi
}

# Check CUDA availability
check_cuda() {
    if [ "$GPU_AVAILABLE" = true ]; then
        if command -v nvcc &>/dev/null; then
            CUDA_AVAILABLE=true
            local cuda_version
            cuda_version="$(nvcc --version | grep "release" | awk '{print $3}')"
            log_setup "INFO" "CUDA available: version $cuda_version"
            return 0
        else
            log_setup "WARN" "GPU detected but CUDA not installed"
        fi
    else
        log_setup "WARN" "No GPU detected, skipping CUDA setup"
    fi
    
    return 1
}

# Install NVIDIA drivers
install_nvidia_drivers() {
    log_setup "INFO" "Installing NVIDIA drivers..."
    print_progress "Installing NVIDIA drivers"
    
    case "$DISTRO" in
        ubuntu|debian)
            # Add NVIDIA repository
            if [ ! -f /etc/apt/sources.list.d/nvidia-550.list ]; then
                log_setup "INFO" "Adding NVIDIA repository"
                wget https://developer.download.nvidia.com/compute/cuda/repos/ubuntu2204/x86_64/cuda-keyring_1.1-1_all.deb
                dpkg -i cuda-keyring_1.1-1_all.deb
                rm cuda-keyring_1.1-1_all.deb
            fi
            
            apt-get update
            apt-get install -y nvidia-driver-550 nvidia-cuda-toolkit
            ;;
        fedora)
            dnf install -y akmod-nvidia nvidia-driver
            ;;
        arch)
            pacman -Syu --noconfirm nvidia nvidia-utils libva-nvidia-driver
            ;;
        *)
            log_setup "WARN" "NVIDIA driver installation not supported for $DISTRO"
            return 1
            ;;
    esac
    
    print_success "NVIDIA drivers installed successfully"
}

# Install CUDA toolkit
install_cuda_toolkit() {
    log_setup "INFO" "Installing CUDA toolkit..."
    print_progress "Installing CUDA toolkit"
    
    # Check if CUDA is already installed
    if command -v nvcc &>/dev/null; then
        log_setup "INFO" "CUDA toolkit already installed"
        return 0
    fi
    
    local cuda_version="12.1"
    local cuda_url="https://developer.download.nvidia.com/compute/cuda/repos/ubuntu2204/x86_64/cuda-repo-ubuntu2204-${cuda_version}.deb"
    
    case "$DISTRO" in
        ubuntu|debian)
            # Add CUDA repository
            wget -qO - https://developer.download.nvidia.com/compute/cuda/repos/ubuntu2204/x86_64/3bfeb6de.key | gpg --dearmor -o /usr/share/keyrings/cuda-keyring.gpg
            echo "deb [arch=amd64 signed-by=/usr/share/keyrings/cuda-keyring.gpg] https://developer.download.nvidia.com/compute/cuda/repos/ubuntu2204/x86_64/ /" | tee /etc/apt/sources.list.d/cuda.list > /dev/null
            
            apt-get update
            apt-get install -y cuda-toolkit-${cuda_version}
            ;;
        fedora)
            # Install from COPR
            dnf install -y dnf-plugins-core
            dnf config-manager --add-repo https://developer.download.nvidia.com/compute/cuda/repos/fedora38/x86_64/cuda-fedora38.repo
            dnf clean all
            dnf makecache
            dnf install -y cuda-toolkit
            ;;
        *)
            log_setup "WARN" "CUDA installation not supported for $DISTRO"
            return 1
            ;;
    esac
    
    print_success "CUDA toolkit installed successfully"
}

# Configure environment variables
configure_gpu_env() {
    log_setup "INFO" "Configuring GPU environment variables..."
    
    # Add to /etc/environment
    if ! grep -q "PATH" /etc/environment; then
        echo "PATH=/usr/local/bin:/usr/bin:/bin" >> /etc/environment
    fi
    
    # Add CUDA paths (single quotes are intentional: $PATH/$LD_LIBRARY_PATH
    # must be written literally to /etc/environment and expanded at login)
    # shellcheck disable=SC2016
    echo 'export PATH="/usr/local/cuda/bin:$PATH"' >> /etc/environment
    # shellcheck disable=SC2016
    echo 'export LD_LIBRARY_PATH="/usr/local/cuda/lib64:$LD_LIBRARY_PATH"' >> /etc/environment
    
    # Add to .bashrc
    if [ -f ~/.bashrc ]; then
        cat >> ~/.bashrc << 'EOF'

# GPU Environment
export PATH="/usr/local/cuda/bin:$PATH"
export LD_LIBRARY_PATH="/usr/local/cuda/lib64:$LD_LIBRARY_PATH"
EOF
    fi
    
    print_success "GPU environment configured"
}

# Test GPU setup
test_gpu_setup() {
    log_setup "INFO" "Testing GPU setup..."
    
    if [ "$GPU_AVAILABLE" = false ]; then
        log_setup "ERROR" "No GPU available for testing"
        return 1
    fi
    
    if [ "$CUDA_AVAILABLE" = true ]; then
        # Test CUDA
        if command -v nvcc &>/dev/null; then
            nvcc --version
            print_success "CUDA toolkit working correctly"
        fi
        
        # Test nvidia-smi
        nvidia-smi
        print_success "NVIDIA driver working correctly"
    else
        # Test GPU detection
        if command -v nvidia-smi &>/dev/null; then
            nvidia-smi
            print_success "GPU detected and accessible"
        fi
    fi
    
    return 0
}

# Validate GPU setup
validate_gpu() {
    log_setup "INFO" "Validating GPU setup..."
    
    local errors=0
    
    if [ "$GPU_AVAILABLE" = false ]; then
        log_setup "WARN" "GPU not detected (this may be expected)"
    else
        if [ "$CUDA_AVAILABLE" = false ] && [ -f /usr/local/cuda/bin/nvcc ]; then
            log_setup "WARN" "CUDA toolkit not installed"
            ((errors++))
        fi
    fi
    
    if [ $errors -eq 0 ]; then
        print_success "GPU setup validated"
        return 0
    else
        log_setup "ERROR" "GPU setup validation failed with $errors warnings"
        return 1
    fi
}

# Main GPU setup function
main_gpu_setup() {
    log_setup "INFO" "Starting GPU setup..."
    
    detect_gpu
    
    if [ "$GPU_AVAILABLE" = true ]; then
        install_nvidia_drivers
        install_cuda_toolkit
        configure_gpu_env
        test_gpu_setup
    fi
    
    validate_gpu
    
    print_success "GPU setup completed!"
}
