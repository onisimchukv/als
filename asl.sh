#!/bin/bash
# ASL - Agentic Linux Setup
# One-command setup for local agent development environments
#
# Usage: ./asl.sh [OPTIONS]
#
# Options:
#   --install              Full installation
#   --install --skip gpu   Skip GPU setup
#   --install --skip docker Skip Docker setup
#   --install --skip opt   Skip optimization
#   --install --skip tools Skip dev tools
#   --install --skip mcp   Skip MCP servers
#   --install --with-agents Install agent frameworks
#   --service enable       Enable llama.cpp systemd service
#   --service start        Start llama.cpp service
#   --service stop         Stop llama.cpp service
#   --service status       Check service status
#   --service disable      Disable llama.cpp service
#   --secrets rotate       Rotate all secrets
#   --secrets list         List stored secrets
#   --secrets backup       Backup secrets
#   --secrets restore      Restore from backup
#   --cleanup              Run cleanup
#   --status               Check installation status
#   --uninstall            Remove everything
#   --help                 Show this help message
#
# Example:
#   ./asl.sh --install
#   ./asl.sh --install --skip gpu --skip docker
#   ./asl.sh --service enable
#   ./asl.sh --secrets rotate
#   ./asl.sh --cleanup

set -euo pipefail

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ASL_DIR="${SCRIPT_DIR}"

# Initialize hardware detection variables
HARDWARE_DETECT=false
HARDWARE_OPTIMIZE=false
HARDWARE_STATUS=false

# Other global variables
INSTALL=false
INSTALL_GPU=true
INSTALL_DOCKER=true
INSTALL_OPT=false
INSTALL_TOOLS=true
INSTALL_MCP=false
INSTALL_AGENTS=false
SERVICE_ENABLED=false
SERVICE_START=false
SERVICE_STOP=false
SERVICE_STATUS=false
SECRETS_ROTATE=false
SECRETS_LIST=false
SECRETS_BACKUP=false
SECRETS_RESTORE=false
CLEANUP=false
STATUS=false
UNINSTALL=false
DISTRO=""
PACKAGE_MANAGER=""
HAS_GPU=false
CUDA_VERSION=""
LOG_LEVEL="INFO"
VERSION="1.0.0"
DEFAULT_CONFIG="${ASL_DIR}/asl.conf"
BACKUP_DIR="${ASL_DIR}/backups"
LOG_FILE="${ASL_DIR}/asl.log"
SERVICE_NAME="llama.cpp"
DRY_RUN=false  # Dry-run mode flag

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Version
VERSION="1.0.0"

# Default configuration
DEFAULT_CONFIG="${ASL_DIR}/asl.conf"
BACKUP_DIR="${ASL_DIR}/backups"

# Logging
LOG_FILE="${ASL_DIR}/asl.log"
LOG_LEVEL="INFO"

# Installation flags
INSTALL_GPU=true
INSTALL_DOCKER=true
INSTALL_OPT=true
INSTALL_TOOLS=true
INSTALL_MCP=true
INSTALL_AGENTS=false
INSTALL_SECURITY_TOOLS=false  # Security tools are now optional (security best practice)

# Service configuration
SERVICE_NAME="llama.cpp"
SERVICE_ENABLED=false

# Detection
DISTRO=""
PACKAGE_MANAGER=""
HAS_GPU=false
CUDA_VERSION=""

# Initialize
init() {
    echo_banner
    echo "[INFO] ASL v${VERSION} - Agentic Linux Setup"
    echo "[INFO] Starting initialization..."
    
    # Check dry-run mode
    if [ "$DRY_RUN" = true ]; then
        echo ""
        echo -e "${YELLOW}⚠ DRY-RUN MODE${NC}"
        echo -e "${YELLOW}No changes will be made. This is for preview purposes only.${NC}"
        echo ""
    fi
    
    # Detect distro
    detect_distro
    
    # Check for existing config
    if [ -f "$DEFAULT_CONFIG" ]; then
        source "$DEFAULT_CONFIG"
        echo "[INFO] Configuration loaded from $DEFAULT_CONFIG"
    fi
    
    # Create backup directory
    mkdir -p "$BACKUP_DIR"
    
    # Parse arguments
    parse_arguments "$@"
    
    # Handle dry-run for install
    if [ "$INSTALL" = true ] && [ "$DRY_RUN" = true ]; then
        echo ""
        echo -e "${CYAN}╔═══════════════════════════════════════════════════════════╗${NC}"
        echo -e "${CYAN}║         ${GREEN}DRY-RUN PREVIEW${NC}                                          ║${NC}"
        echo -e "${CYAN}╚═══════════════════════════════════════════════════════════╝${NC}"
        echo ""
        echo "[DRY-RUN] Would install base system packages..."
        echo "[DRY-RUN] Would install Python environment..."
        echo "[DRY-RUN] Would install AI/ML libraries..."
        echo "[DRY-RUN] Would install development tools..."
        echo "[DRY-RUN] Would install Docker and container tools..."
        if [ "$INSTALL_SECURITY_TOOLS" = "true" ]; then
            echo "[DRY-RUN] Would install security tools (requires confirmation)..."
        else
            echo "[DRY-RUN] Would skip security tools (INSTALL_SECURITY_TOOLS=false)"
        fi
        echo ""
        echo -e "${GREEN}✓ Dry-run preview complete${NC}"
        echo -e "${GREEN}✓ No changes were made${NC}"
        echo ""
        echo "To perform the actual installation, run:"
        echo "  ${BLUE}./asl.sh --install${NC}"
        exit 0
    fi
    
    # Handle hardware commands after argument parsing
    if [ "$HARDWARE_DETECT" = true ]; then
        handle_hardware_detect
        exit 0
    fi
    
    if [ "$HARDWARE_OPTIMIZE" = true ]; then
        handle_hardware_optimize
        exit 0
    fi
    
    if [ "$HARDWARE_STATUS" = true ]; then
        handle_hardware_status
        exit 0
    fi
}

echo_banner() {
    echo ""
    echo -e "${CYAN}╔═══════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║         ${GREEN}ASL${NC} - ${YELLOW}Agentic Linux Setup${NC}                          ║${NC}"
    echo -e "${CYAN}║         One-command setup for agent development           ║${NC}"
    echo -e "${CYAN}╚═══════════════════════════════════════════════════════════╝${NC}"
    echo ""
}

detect_distro() {
    echo "[INFO] Detecting distribution..."
    
    if [ -f /etc/debian_version ]; then
        DISTRO="debian"
        if [ -f /etc/lsb-release ]; then
            . /etc/lsb-release
            if [ -n "$DISTRIB_ID" ] && [ "$DISTRIB_ID" = "Ubuntu" ]; then
                DISTRO="ubuntu"
            fi
        fi
        PACKAGE_MANAGER="apt"
        echo "[INFO] Detected: ${DISTRO} $(lsb_release -r 2>/dev/null | cut -d' ' -f2 || cat /etc/debian_version | cut -d'.' -f1)"
    elif [ -f /etc/fedora-release ] || [ -f /etc/redhat-release ]; then
        DISTRO="fedora"
        if [ -f /etc/os-release ]; then
            . /etc/os-release
            if [ "${ID}" = "rhel" ]; then
                DISTRO="redhat"
            elif [ "${ID}" = "centos" ]; then
                DISTRO="centos"
            fi
        fi
        PACKAGE_MANAGER="dnf"
        echo "[INFO] Detected: ${DISTRO} $(cat /etc/fedora-release 2>/dev/null | cut -d' ' -f3 || cat /etc/redhat-release | cut -d' ' -f3)"
    elif [ -f /etc/arch-release ] || command -v pacman &> /dev/null; then
        DISTRO="arch"
        PACKAGE_MANAGER="pacman"
        echo "[INFO] Detected: ${DISTRO} $(pacman -V 2>/dev/null | cut -d' ' -f2 || uname -r)"
    elif command -v zypper &> /dev/null; then
        DISTRO="opensuse"
        PACKAGE_MANAGER="zypper"
        echo "[INFO] Detected: ${DISTRO} $(zypper --version 2>/dev/null | head -1 || uname -r)"
    else
        echo "[ERROR] Unsupported distribution. Cannot proceed with installation."
        exit 1
    fi
}

parse_arguments() {
    local args=("$@")
    local i=0
    local CONTINUE_PARSING=true
    
    # Initialize hardware detection variables
    HARDWARE_DETECT=false
    HARDWARE_OPTIMIZE=false
    HARDWARE_STATUS=false
    
    while [ $i -lt ${#args[@]} ] && [ "$CONTINUE_PARSING" = true ]; do
        case "${args[$i]}" in
            --install)
                INSTALL=true
                shift
                while [ $i -lt ${#args[@]} ]; do
                    case "${args[$i]}" in
                        --skip)
                            i=$((i + 1))
                            case "${args[$i]}" in
                                gpu) INSTALL_GPU=false ;;
                                docker) INSTALL_DOCKER=false ;;
                                opt) INSTALL_OPT=false ;;
                                tools) INSTALL_TOOLS=false ;;
                                mcp) INSTALL_MCP=false ;;
                                agents) INSTALL_AGENTS=false ;;
                            esac
                            ;;
                        --with-agents)
                            INSTALL_AGENTS=true
                            ;;
                        --with-security-tools)
                            INSTALL_SECURITY_TOOLS=true
                            echo "[WARN] Security tools include penetration testing utilities:"
                            echo "  - metasploit, hydra, hashcat, wifite, bettercap"
                            echo "  - sqlmap, nikto, wpscan, nuclei, burpsuite"
                            echo ""
                            read -p "  Continue with installation? (This may be flagged by security scanners): " -n 1 -r
                            echo
                            if [[ ! $REPLY =~ ^[Yy]$ ]]; then
                                echo "Installation cancelled."
                                exit 1
                            fi
                            INSTALL_SECURITY_TOOLS=true
                            ;;
                        --dry-run)
                            echo "[WARN] DRY-RUN MODE - No changes will be made"
                            echo "[WARN] This mode is for previewing changes only"
                            ;;
                    esac
                    i=$((i + 1))
                done
                ;;
            --service)
                i=$((i + 1))
                case "${args[$i]}" in
                    enable) SERVICE_ENABLED=true ;;
                    start) SERVICE_START=true ;;
                    stop) SERVICE_STOP=true ;;
                    status) SERVICE_STATUS=true ;;
                    disable) SERVICE_ENABLED=false ;;
                esac
                ;;
            --secrets)
                i=$((i + 1))
                case "${args[$i]}" in
                    rotate) SECRETS_ROTATE=true ;;
                    list) SECRETS_LIST=true ;;
                    backup) SECRETS_BACKUP=true ;;
                    restore) SECRETS_RESTORE=true ;;
                esac
                ;;
            --cleanup)
                CLEANUP=true
                ;;
            --status)
                STATUS=true
                ;;
            --uninstall)
                if [ "$DRY_RUN" = true ]; then
                    echo ""
                    echo -e "${YELLOW}⚠ DRY-RUN MODE${NC}"
                    echo -e "${YELLOW}No changes will be made.${NC}"
                    echo ""
                    echo "[DRY-RUN] Would uninstall ASL..."
                    echo "[DRY-RUN] Would remove:"
                    echo "  - All installed packages"
                    echo "  - Configuration files"
                    echo "  - User data and settings"
                    echo ""
                    echo -e "${GREEN}✓ Dry-run complete${NC}"
                    echo -e "${GREEN}✓ No changes were made${NC}"
                    exit 0
                fi
                UNINSTALL=true
                ;;
            --version)
                echo "ASL v${VERSION}"
                exit 0
                ;;
            --dry-run)
                DRY_RUN=true
                echo "[WARN] DRY-RUN MODE - No changes will be made"
                echo "[WARN] This mode is for previewing changes only"
                ;;
            --help)
                show_help
                exit 0
                ;;
            --hardware)
                HARDWARE_DETECT=false
                HARDWARE_OPTIMIZE=false
                HARDWARE_STATUS=false
                i=$((i + 1))
                CONTINUE_PARSING=false
                case "${args[$i]}" in
                    detect)
                        HARDWARE_DETECT=true
                        CONTINUE_PARSING=false
                        ;;
                    optimize)
                        HARDWARE_OPTIMIZE=true
                        CONTINUE_PARSING=false
                        ;;
                    status)
                        HARDWARE_STATUS=true
                        CONTINUE_PARSING=false
                        ;;
                    *)
                        echo "[WARN] Unknown hardware option: ${args[$i]}"
                        i=$((i + 1))
                        ;;
                esac
                ;;
            *)
                echo "[WARN] Unknown option: ${args[$i]}"
                i=$((i + 1))
                ;;
        esac
        i=$((i + 1))
    done
    
    # Default to install if no command specified
    if [ "$STATUS" = false ] && [ "$UNINSTALL" = false ] && [ "$CLEANUP" = false ] && [ "$SERVICE_START" = false ] && [ "$SERVICE_STOP" = false ] && [ "$SERVICE_STATUS" = false ] && [ "$SECRETS_ROTATE" = false ] && [ "$SECRETS_LIST" = false ] && [ "$SECRETS_BACKUP" = false ] && [ "$SECRETS_RESTORE" = false ] && [ "$HARDWARE_DETECT" = false ] && [ "$HARDWARE_OPTIMIZE" = false ] && [ "$HARDWARE_STATUS" = false ]; then
        if [ "$DRY_RUN" = true ] && [ "$INSTALL" = false ]; then
            echo "[WARN] No command specified. Running in DRY-RUN mode with --help"
            show_help
            exit 0
        elif [ "$DRY_RUN" = true ] && [ "$INSTALL" = true ]; then
            # Dry-run with install specified - show preview
            echo ""
            echo -e "${CYAN}╔═══════════════════════════════════════════════════════════╗${NC}"
            echo -e "${CYAN}║         ${GREEN}DRY-RUN PREVIEW${NC}                                          ║${NC}"
            echo -e "${CYAN}╚═══════════════════════════════════════════════════════════╝${NC}"
            echo ""
            echo "[DRY-RUN] Would install base system packages..."
            echo "[DRY-RUN] Would install Python environment..."
            echo "[DRY-RUN] Would install AI/ML libraries..."
            echo "[DRY-RUN] Would install development tools..."
            echo "[DRY-RUN] Would install Docker and container tools..."
            if [ "$INSTALL_SECURITY_TOOLS" = "true" ]; then
                echo "[DRY-RUN] Would install security tools (requires confirmation)..."
            else
                echo "[DRY-RUN] Would skip security tools (INSTALL_SECURITY_TOOLS=false)"
            fi
            echo ""
            echo -e "${GREEN}✓ Dry-run preview complete${NC}"
            echo -e "${GREEN}✓ No changes were made${NC}"
            echo ""
            echo "To perform the actual installation, run:"
            echo "  ${BLUE}./asl.sh --install${NC}"
            exit 0
        else
            INSTALL=true
        fi
    fi
}

# Hardware detection command
handle_hardware_detect() {
    echo ""
    echo -e "${CYAN}🔍 Detecting Storage Hardware${NC}"
    echo ""
    
    # Source the detection script
    source "$(dirname "$0")/optimize/optimize_hardware_detect.sh"
    
    detect_all
    
    echo ""
}

# Hardware optimization command
handle_hardware_optimize() {
    echo ""
    echo -e "${CYAN}⚙️ Applying Hardware-Aware Optimizations${NC}"
    echo ""
    
    # Source the optimization scripts
    source "$(dirname "$0")/optimize/optimize_hardware_detect.sh"
    source "$(dirname "$0")/optimize/optimize_filesystem.sh"
    source "$(dirname "$0")/optimize/optimize_kernel.sh"
    
    # Detect hardware
    detect_all
    
    # Apply optimizations based on detected hardware
    run_filesystem_optimization
    apply_kernel_parameters
    
    echo ""
}

# Hardware status command
handle_hardware_status() {
    echo ""
    echo -e "${CYAN}📊 Hardware Optimization Status${NC}"
    echo ""
    
    # Source the optimization scripts
    source "$(dirname "$0")/optimize/optimize_filesystem.sh"
    source "$(dirname "$0")/optimize/optimize_kernel.sh"
    
    show_filesystem_optimization_status
    show_kernel_optimization_status
    
    echo ""
}

show_help() {
    echo ""
    echo -e "${BLUE}ASL${NC} - ${YELLOW}Agentic Linux Setup${NC} v${VERSION}"
    echo ""
    echo -e "${CYAN}Usage:${NC} ./asl.sh [OPTIONS]"
    echo ""
    echo -e "${GREEN}Installation:${NC}"
    echo "  ${BLUE}--install${NC}                    Full installation"
    echo "  ${BLUE}--install --skip gpu${NC}         Skip GPU setup"
    echo "  ${BLUE}--install --skip docker${NC}      Skip Docker setup"
    echo "  ${BLUE}--install --skip opt${NC}         Skip optimization"
    echo "  ${BLUE}--install --skip tools${NC}       Skip dev tools"
    echo "  ${BLUE}--install --skip mcp${NC}         Skip MCP servers"
    echo "  ${BLUE}--install --with-agents${NC}      Install agent frameworks"
    echo "  ${BLUE}--install --with-security-tools${NC}  Install security/penetration testing tools (requires confirmation)"
    echo ""
    echo -e "${GREEN}Service Management:${NC}"
    echo "  ${BLUE}--service enable${NC}             Enable llama.cpp systemd service"
    echo "  ${BLUE}--service start${NC}              Start llama.cpp service"
    echo "  ${BLUE}--service stop${NC}               Stop llama.cpp service"
    echo "  ${BLUE}--service status${NC}             Check service status"
    echo "  ${BLUE}--service disable${NC}            Disable llama.cpp service"
    echo ""
    echo -e "${GREEN}Secrets Management:${NC}"
    echo "  ${BLUE}--secrets rotate${NC}             Rotate all secrets"
    echo "  ${BLUE}--secrets list${NC}               List stored secrets"
    echo "  ${BLUE}--secrets backup${NC}             Backup secrets"
    echo "  ${BLUE}--secrets restore${NC}            Restore from backup"
    echo ""
    echo -e "${GREEN}Maintenance:${NC}"
    echo "  ${BLUE}--cleanup${NC}                    Run cleanup"
    echo "  ${BLUE}--status${NC}                     Check installation status"
    echo "  ${BLUE}--uninstall${NC}                  Remove everything"
    echo ""
    echo -e "${GREEN}Version Info:${NC}"
    echo "  ${BLUE}--version${NC}                    Show version number"
    echo ""
    echo -e "${GREEN}Hardware Optimization:${NC}"
    echo "  ${BLUE}--hardware detect${NC}           Detect storage hardware type"
    echo "  ${BLUE}--hardware optimize${NC}         Apply hardware-aware optimizations"
    echo "  ${BLUE}--hardware status${NC}            Show applied hardware optimizations"
    echo ""
    echo -e "${YELLOW}Examples:${NC}"
    echo "  ${BLUE}./asl.sh --install${NC}"
    echo "  ${BLUE}./asl.sh --install --skip gpu --skip docker${NC}"
    echo "  ${BLUE}./asl.sh --service enable${NC}"
    echo "  ${BLUE}./asl.sh --secrets rotate${NC}"
    echo "  ${BLUE}./asl.sh --cleanup${NC}"
}

log() {
    local level="$1"
    shift
    local message="$*"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    case "$level" in
        DEBUG)
            if [ "$LOG_LEVEL" = "DEBUG" ]; then
                echo -e "[DEBUG] ${timestamp} ${message}" | tee -a "$LOG_FILE"
            fi
            ;;
        INFO)
            echo -e "[INFO] ${timestamp} ${message}" | tee -a "$LOG_FILE"
            ;;
        WARN)
            echo -e "[WARN] ${timestamp} ${message}" | tee -a "$LOG_FILE"
            ;;
        ERROR)
            echo -e "[ERROR] ${timestamp} ${message}" | tee -a "$LOG_FILE"
            ;;
    esac
}

check_requirements() {
    echo "[INFO] Checking requirements..."
    
    # Check root or sudo
    if [ "$EUID" -ne 0 ]; then
        log "WARN" "Not running as root. Some operations may require elevated privileges."
        echo -e "${YELLOW}[WARN]${NC} Not running as root. Some operations may require sudo."
    fi
    
    # Check for essential commands
    local missing=()
    for cmd in curl wget git jq; do
        if ! command -v "$cmd" &> /dev/null; then
            missing+=("$cmd")
        fi
    done
    
    if [ ${#missing[@]} -gt 0 ]; then
        log "ERROR" "Missing required commands: ${missing[*]}"
        echo -e "${RED}[ERROR]${NC} Missing required commands: ${missing[*]}"
        return 1
    fi
    
    return 0
}

print_progress() {
    local message="$1"
    local width="${2:-50}"
    
    printf "${CYAN}🔄 ${message}${NC}"
    for i in $(seq 1 $width); do
        printf "="
    done
    printf "\n"
}

print_success() {
    local message="$1"
    echo ""
    echo -e "${GREEN}✓ ${message}${NC}"
}

print_error() {
    local message="$1"
    echo ""
    echo -e "${RED}✗ ${message}${NC}"
}

print_warning() {
    local message="$1"
    echo ""
    echo -e "${YELLOW}⚠ ${message}${NC}"
}

backup_config() {
    local backup_file="${BACKUP_DIR}/asl.conf.$(date +%Y%m%d_%H%M%S).bak"
    
    if [ -f "$DEFAULT_CONFIG" ]; then
        cp "$DEFAULT_CONFIG" "$backup_file"
        log "INFO" "Configuration backed up to $backup_file"
        echo -e "${GREEN}✓${NC} Configuration backed up to $backup_file"
    fi
}

create_config() {
    cat > "$DEFAULT_CONFIG" << 'EOF'
# ASL Configuration File
# Generated by ASL v1.0.0

# Installation Options
INSTALL_GPU=true
INSTALL_DOCKER=true
INSTALL_OPT=false
INSTALL_TOOLS=true
INSTALL_MCP=false
INSTALL_AGENTS=false

# Python Environment
PYTHON_VERSION="3.11"
VIRTUAL_ENV_DIR="${HOME}/.asl/env"

# Docker Configuration
DOCKER_ENABLED=true
DOCKER_COMPOSE_ENABLED=true
DOCKER_GROUP_ENABLED=true

# GPU Configuration
CUDA_ENABLED=true
GPU_DRIVER_VERSION="latest"

# Llama.cpp Service
LLAMA_CPP_ENABLED=true
LLAMA_CPP_MODEL_PATH="${HOME}/.asl/models"
LLAMA_CPP_PORT=8080
LLAMA_CPP_WORKERS=2
LLAMA_CPP_LOG_LEVEL=info

# Secrets
SECRETS_DIR="${HOME}/.asl/secrets"
SECRETS_ENCRYPTION="age"

# Cleanup Settings
CLEANUP_DOCKER=true
CLEANUP_PIP=true
CLEANUP_CACHE=true
CLEANUP_LOGS=true
LOG_RETENTION_DAYS=7

# Optimization Settings
OPTIMIZE_FILESYSTEM=false
OPTIMIZE_KERNEL=false
EOF
    log "INFO" "Configuration file created at $DEFAULT_CONFIG"
    echo -e "${GREEN}✓${NC} Configuration file created at $DEFAULT_CONFIG"
}

# Main execution
init "$@"
