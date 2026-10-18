#!/bin/bash
# ASL - Installation Functions
# Handles core package installation and system setup

set -euo pipefail

# Source parent scripts
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/asl.sh"
source "${SCRIPT_DIR}/setup/setup_functions.sh"

# Installation tracking
INSTALL_START_TIME=""
INSTALL_END_TIME=""
INSTALL_DURATION=""

# Install base system packages
install_base_packages() {
    log_setup "INFO" "Installing base system packages..."
    print_progress "Installing base packages"
    
    backup_config
    
    case "$DISTRO" in
        ubuntu|debian)
            apt-get update
            apt-get install -y \
                curl \
                wget \
                git \
                jq \
                nano \
                vim \
                htop \
                net-tools \
                iputils-ping \
                dnsutils \
                sudo \
                ca-certificates \
                gnupg \
                lsb-release \
                software-properties-common \
                apt-transport-https \
                build-essential \
                pkg-config \
                libssl-dev \
                libffi-dev \
                python3-dev \
                python3-pip \
                python3-venv \
                python3-full \
                python3-tk \
                tzdata \
                netcat-openbsd \
                lm-sensors \
                iotop \
                lsof \
                strace \
                sysstat \
                procps \
                pciutils \
                dmidecode \
                ethtool \
                fuse2fs \
                exfat-fuse \
                exfat-utils \
                xz-utils \
                zip \
                unzip \
                bzip2 \
                p7zip-full \
                file \
                tree \
                lynx \
                less \
                procps \
                iproute2 \
                psmisc \
                soc \
                sysvinit-utils \
                util-linux \
                vim-tiny \
                python3-minimal \
                python3 \
                python3.10 \
                python3.11 \
                python3.12 \
                python3.13
            ;;
        fedora)
            dnf update -y
            dnf install -y \
                curl \
                wget \
                git \
                jq \
                nano \
                vim-enhanced \
                htop \
                net-tools \
                iputils \
                sudo \
                ca-certificates \
                gnupg \
                lsb-versions \
                buildsystem \
                make \
                gcc \
                gcc-c++ \
                python3-devel \
                python3-pip \
                python3-virtualenv \
                netcat \
                sysstat \
                lsof \
                strace \
                pciutils \
                ethtool \
                fuse \
                xz \
                zip \
                unzip \
                bzip2 \
                file \
                tree \
                less \
                procps-ng \
                iproute \
                psmisc
            ;;
        rhel|centos)
            dnf update -y
            dnf install -y \
                curl \
                wget \
                git \
                jq \
                nano \
                vim-minimal \
                htop \
                net-tools \
                iputils \
                sudo \
                ca-certificates \
                gnupg2 \
                lsb-versions \
                gcc \
                gcc-c++ \
                python3-devel \
                python3-pip \
                netcat \
                sysstat \
                lsof \
                strace \
                pciutils \
                ethtool \
                fuse \
                xz \
                zip \
                unzip \
                bzip2 \
                file \
                tree \
                less \
                procps-ng \
                iproute \
                psmisc \
                make \
                pkg-config \
                libffi-devel \
                openssl-devel
            ;;
        arch)
            pacman -Syu --noconfirm \
                curl \
                wget \
                git \
                jq \
                nano \
                vim \
                htop \
                net-tools \
                sudo \
                ca-certificates \
                base-devel \
                python \
                python-pip \
                virtualenv \
                netcat \
                sysstat \
                lsof \
                strace \
                pciutils \
                ethtool \
                xz \
                zip \
                unzip \
                bzip2 \
                file \
                tree \
                less \
                procps \
                iproute2 \
                psmisc
            ;;
        opensuse)
            zypper refresh
            zypper install -y \
                curl \
                wget \
                git \
                jq \
                nano \
                vim \
                htop \
                net-tools \
                sudo \
                ca-certificates \
                gnupg \
                build \
                gcc \
                gcc-c++ \
                python3-devel \
                python3-pip \
                python3-virtualenv \
                netcat \
                sysstat \
                lsof \
                strace \
                pciutils \
                ethtool \
                fuse \
                zip \
                unzip \
                file \
                tree \
                less \
                procps \
                iproute \
                psmisc
            ;;
        *)
            log_setup "ERROR" "Unsupported distribution: $DISTRO"
            return 1
            ;;
    esac
    
    print_success "Base packages installed successfully"
}

# Install Python environment
install_python_env() {
    log_setup "INFO" "Installing Python environment..."
    print_progress "Setting up Python environment"
    
    case "$DISTRO" in
        ubuntu|debian)
            add-apt-repository -y ppa:deadsnakes/ppa
            apt-get update
            apt-get install -y \
                python3.10 \
                python3.11 \
                python3.12 \
                python3.13 \
                python3.10-venv \
                python3.11-venv \
                python3.12-venv \
                python3.13-venv \
                python3.10-dev \
                python3.11-dev \
                python3.12-dev \
                python3.13-dev \
                python3.10-pip \
                python3.11-pip \
                python3.12-pip \
                python3.13-pip
            ;;
        fedora)
            dnf install -y \
                python3 \
                python3-pip \
                python3-devel \
                python3-virtualenv \
                python3-venv
            ;;
        arch)
            pacman -Syu --noconfirm \
                python \
                python-pip \
                python-virtualenv \
                python-venv
            ;;
        *)
            log_setup "ERROR" "Unsupported distribution for Python installation: $DISTRO"
            return 1
            ;;
    esac
    
    print_success "Python environment installed successfully"
}

# Install AI/ML libraries
install_ai_ml_libs() {
    log_setup "INFO" "Installing AI/ML libraries..."
    print_progress "Installing AI/ML libraries"
    
    pip3 install --upgrade pip
    pip3 install \
        numpy \
        scipy \
        pandas \
        scikit-learn \
        torch \
        torchvision \
        torchaudio \
        transformers \
        langchain \
        langchain-community \
        langchain-openai \
        openai \
        aiohttp \
        httpx \
        requests \
        pydantic \
        pydantic-settings \
        uvicorn \
        fastapi \
        python-dotenv \
        jupyter \
        jupyterlab \
        nbconvert \
        matplotlib \
        seaborn \
        plotly \
        pillow \
        tqdm \
        rich \
        click \
        typer \
        pyyaml \
        jsonschema \
        cryptography \
        paramiko \
        pynacl \
        cffi \
        bcrypt
    
    print_success "AI/ML libraries installed successfully"
}

# Install development tools
install_dev_tools() {
    log_setup "INFO" "Installing development tools..."
    print_progress "Installing development tools"
    
    case "$DISTRO" in
        ubuntu|debian)
            apt-get install -y \
                nodejs \
                npm \
                nvm \
                yarn \
                cmake \
                ninja-build \
                libgtk-3-dev \
                libglib2.0-dev \
                libgdk-pixbuf2.0-dev \
                pkg-config \
                libssl-dev \
                libffi-dev \
                libjpeg-dev \
                libpng-dev \
                zlib1g-dev \
                libatlas-base-dev \
                gfortran \
                liblapack-dev \
                libblas-dev \
                libopenblas-dev
            ;;
        fedora)
            dnf install -y \
                nodejs \
                npm \
                yarn \
                cmake \
                ninja-build \
                gtk3 \
                glib2-devel \
                pkgconf \
                openssl-devel \
                libffi-devel \
                libjpeg-turbo-devel \
                libpng-devel \
                zlib-devel \
                gcc-gfortran \
                lapack-devel \
                blas-devel \
                openblas-devel
            ;;
        arch)
            pacman -Syu --noconfirm \
                nodejs \
                npm \
                yarn \
                cmake \
                ninja \
                gtk3 \
                glib2 \
                pkgconf \
                openssl \
                libffi \
                libjpeg-turbo \
                libpng \
                zlib \
                gcc-fortran \
                lapack \
                blas \
                openblas
            ;;
        *)
            log_setup "ERROR" "Unsupported distribution for dev tools: $DISTRO"
            return 1
            ;;
    esac
    
    print_success "Development tools installed successfully"
}

# Install Docker and container tools
install_docker_tools() {
    log_setup "INFO" "Installing Docker and container tools..."
    print_progress "Installing Docker tools"
    
    case "$DISTRO" in
        ubuntu|debian)
            apt-get install -y \
                docker.io \
                containerd \
                docker-compose \
                podman \
                buildah \
                skopeo \
                crun
            ;;
        fedora)
            dnf install -y \
                container-solutions/container-storage-solutions \
                podman \
                buildah \
                skopeo \
                crun
            ;;
        arch)
            pacman -Syu --noconfirm \
                docker \
                docker-compose \
                podman \
                buildah \
                skopeo
            ;;
        *)
            log_setup "ERROR" "Unsupported distribution for Docker: $DISTRO"
            return 1
            ;;
    esac
    
    print_success "Docker tools installed successfully"
}

# Install system monitoring tools
install_monitoring_tools() {
    log_setup "INFO" "Installing system monitoring tools..."
    print_progress "Installing monitoring tools"
    
    case "$DISTRO" in
        ubuntu|debian)
            apt-get install -y \
                htop \
                iotop \
                nethogs \
                glances \
                bmon \
                vnstat \
                netstat-tcp \
                tcpdump \
                wireshark \
                nmap \
                masscan \
                zmap \
                nbtscan \
                arpscan \
                bettercap \
                aircrack-ng \
                kismet \
                reaver \
                wifite \
                metasploit-framework \
                hydra \
                john \
                hashcat \
                wordlists \
                gobuster \
                dirb \
                gobuster \
                dirsearch \
                ffuf \
                nuclei \
                subfinder \
                amass \
                httpx \
                whatweb \
                httpx \
                sqlmap \
                nikto \
                wpscan \
                burpsuite \
                acunetix \
                owasp-zap \
                nessus \
                openvas \
                wazuh \
                ossec \
                splunk \
                elk-stack \
                grafana \
                prometheus \
                node-exporter \
                blackbox-exporter \
                cadvisor \
                heapster \
                kubernetes-dashboard \
                kubectl \
                helm \
                tiller
            ;;
        fedora)
            dnf install -y \
                htop \
                iotop \
                nethogs \
                glances \
                bmon \
                vnstat \
                tcpdump \
                nmap \
                masscan \
                wireshark \
                nbtscan \
                arpscan \
                aircrack-ng \
                kismet \
                metasploit \
                hydra \
                john \
                hashcat \
                gobuster \
                dirsearch \
                ffuf \
                nuclei \
                subfinder \
                amass \
                whatweb \
                sqlmap \
                nikto \
                wpscan \
                acunetix \
                owasp-zap \
                nessus \
                openvas \
                wazuh \
                grafana \
                prometheus \
                node-exporter \
                kubectl \
                helm
            ;;
        arch)
            pacman -Syu --noconfirm \
                htop \
                iotop \
                nethogs \
                glances \
                bmon \
                vnstat \
                tcpdump \
                nmap \
                masscan \
                wireshark \
                nbtscan \
                arpscan \
                aircrack-ng \
                kismet \
                metasploit \
                hydra \
                john \
                hashcat \
                gobuster \
                dirsearch \
                ffuf \
                nuclei \
                subfinder \
                amass \
                whatweb \
                sqlmap \
                nikto \
                wpscan \
                acunetix \
                owasp-zap \
                nessus \
                openvas \
                wazuh \
                grafana \
                prometheus \
                node-exporter \
                kubectl \
                helm
            ;;
        *)
            log_setup "ERROR" "Unsupported distribution for monitoring tools: $DISTRO"
            return 1
            ;;
    esac
    
    print_success "Monitoring tools installed successfully"
}

# Main installation function
main_install() {
    log_setup "INFO" "Starting ASL installation..."
    
    install_base_packages
    install_python_env
    install_ai_ml_libs
    install_dev_tools
    install_docker_tools
    install_monitoring_tools
    
    INSTALL_END_TIME=$(date +%s)
    INSTALL_DURATION=$((INSTALL_END_TIME - INSTALL_START_TIME))
    
    print_success "ASL installation completed in ${INSTALL_DURATION} seconds"
    print_success "Installation finished successfully!"
}

# Check if packages are installed
check_packages() {
    local package=$1
    case "$DISTRO" in
        ubuntu|debian)
            dpkg -l "$package" | grep -q "^ii"
            ;;
        fedora|rhel|centos)
            rpm -q "$package" &>/dev/null
            ;;
        arch)
            pacman -Q "$package" &>/dev/null
            ;;
        opensuse)
            rpm -q "$package" &>/dev/null
            ;;
        *)
            return 1
            ;;
    esac
}

# Validate installation
validate_installation() {
    log_setup "INFO" "Validating installation..."
    
    local errors=0
    
    if ! command -v python3 &>/dev/null; then
        log_setup "ERROR" "Python3 not found"
        ((errors++))
    fi
    
    if ! command -v pip3 &>/dev/null; then
        log_setup "ERROR" "pip3 not found"
        ((errors++))
    fi
    
    if ! command -v git &>/dev/null; then
        log_setup "ERROR" "git not found"
        ((errors++))
    fi
    
    if [ $errors -eq 0 ]; then
        print_success "Installation validation passed"
        return 0
    else
        log_setup "ERROR" "Installation validation failed with $errors errors"
        return 1
    fi
}
