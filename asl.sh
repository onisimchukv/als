#!/bin/bash
# ASL - Agentic Linux Setup
# One-command setup for local agent development environments
#
# Usage: ./asl.sh [OPTIONS]
#
# Options:
#   --install                        Full installation
#   --install --skip gpu             Skip GPU setup
#   --install --skip docker          Skip Docker setup
#   --install --skip opt             Skip optimization
#   --install --skip tools           Skip dev tools
#   --install --skip mcp             Skip MCP servers
#   --install --with-agents          Install agent frameworks
#   --install --with-security-tools  Install security/pen-testing tools (asks for confirmation)
#   --service enable                 Enable llama.cpp systemd service
#   --service start                  Start llama.cpp service
#   --service stop                   Stop llama.cpp service
#   --service status                 Check service status
#   --service disable                Disable llama.cpp service
#   --secrets rotate                 Rotate all secrets
#   --secrets list                   List stored secrets
#   --secrets backup                 Backup secrets
#   --secrets restore                Restore from latest backup
#   --cleanup                        Run full cleanup
#   --status                         Check installation status
#   --uninstall                      Remove everything
#   --hardware detect                Detect storage hardware type
#   --hardware optimize              Apply hardware-aware optimizations
#   --hardware status                Show applied hardware optimizations
#   --dry-run                        Preview changes without applying them
#   --version                        Show version number
#   --help                           Show this help message
#
# Example:
#   ./asl.sh --install
#   ./asl.sh --install --skip gpu --skip docker
#   ./asl.sh --install --dry-run
#   ./asl.sh --service enable
#   ./asl.sh --secrets rotate
#   ./asl.sh --cleanup

set -euo pipefail

# ---------------------------------------------------------------------------
# Paths and globals (single source of truth; modules must not override these)
# ---------------------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ASL_DIR="${SCRIPT_DIR}"
VERSION="1.1.0"

# XDG base directories (XDG Base Directory Specification, $HOME fallbacks).
# Users may override any of these in their environment.
XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-${HOME}/.config}"
XDG_STATE_HOME="${XDG_STATE_HOME:-${HOME}/.local/state}"
XDG_DATA_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}"
XDG_CACHE_HOME="${XDG_CACHE_HOME:-${HOME}/.cache}"

CONFIG_DIR="${XDG_CONFIG_HOME}/asl"
DEFAULT_CONFIG="${CONFIG_DIR}/asl.conf"
STATE_DIR="${XDG_STATE_HOME}/asl"
DATA_DIR="${XDG_DATA_HOME}/asl"
BACKUP_DIR="${STATE_DIR}/backups"
LOG_FILE="${STATE_DIR}/asl.log"
SECRETS_DIR="${DATA_DIR}/secrets"
LEGACY_ASL_DIR="${HOME}/.asl"
HOOKS_DIR="${ASL_DIR}/hooks"
LOG_LEVEL="INFO"
DRY_RUN=false

# Installation flags (defaults; may be overridden by config file or CLI)
INSTALL=false
INSTALL_GPU=true
INSTALL_DOCKER=true
INSTALL_OPT=false
INSTALL_TOOLS=true
INSTALL_MCP=false
INSTALL_AGENTS=false
INSTALL_SECURITY_TOOLS=false

# Parsed command (exactly one action per invocation)
HARDWARE_ACTION=""   # detect | optimize | status
SERVICE_ACTION=""    # enable | start | stop | status | disable
SECRETS_ACTION=""    # rotate | list | backup | restore
CLEANUP=false
STATUS=false
UNINSTALL=false

# Detection state (filled by detect_distro)
DISTRO=""
DISTRO_VERSION=""
PACKAGE_MANAGER=""

# Colors for output (disabled when not a TTY or NO_COLOR is set)
if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
    RED='\033[0;31m'
    GREEN='\033[0;32m'
    YELLOW='\033[0;33m'
    BLUE='\033[0;34m'
    CYAN='\033[0;36m'
    NC='\033[0m'
else
    RED='' GREEN='' YELLOW='' BLUE='' CYAN='' NC=''
fi

# ---------------------------------------------------------------------------
# Module libraries (function definitions only; asl.sh is the only entry point)
# ---------------------------------------------------------------------------
# shellcheck source=shared/common_functions.sh
source "${SCRIPT_DIR}/shared/common_functions.sh"
# shellcheck source=setup/setup_functions.sh
source "${SCRIPT_DIR}/setup/setup_functions.sh"
# shellcheck source=install/install_functions.sh
source "${SCRIPT_DIR}/install/install_functions.sh"
# shellcheck source=docker/docker_functions.sh
source "${SCRIPT_DIR}/docker/docker_functions.sh"
# shellcheck source=gpu/gpu_functions.sh
source "${SCRIPT_DIR}/gpu/gpu_functions.sh"
# shellcheck source=secrets/secrets_functions.sh
source "${SCRIPT_DIR}/secrets/secrets_functions.sh"
# shellcheck source=services/service_functions.sh
source "${SCRIPT_DIR}/services/service_functions.sh"
# shellcheck source=agents/agent_functions.sh
source "${SCRIPT_DIR}/agents/agent_functions.sh"
# shellcheck source=cleanup/cleanup_functions.sh
source "${SCRIPT_DIR}/cleanup/cleanup_functions.sh"

# ---------------------------------------------------------------------------
# Utility functions
# ---------------------------------------------------------------------------
die() {
    echo -e "${RED}[ERROR]${NC} $*" >&2
    echo "Run './asl.sh --help' for usage." >&2
    exit 2
}

log() {
    local level="$1"
    shift
    local message="$*"
    local timestamp
    timestamp="$(date '+%Y-%m-%d %H:%M:%S')"

    case "$level" in
        DEBUG)
            if [ "$LOG_LEVEL" = "DEBUG" ]; then
                echo "[DEBUG] ${timestamp} ${message}" >> "$LOG_FILE" 2> /dev/null || true
            fi
            ;;
        INFO|WARN|ERROR)
            echo "[${level}] ${timestamp} ${message}" >> "$LOG_FILE" 2> /dev/null || true
            if [ "$level" = "ERROR" ]; then
                echo -e "${RED}[${level}]${NC} ${message}" >&2
            else
                echo "[${level}] ${message}"
            fi
            ;;
        *)
            echo "[${level}] ${message}"
            ;;
    esac
    return 0
}

echo_banner() {
    echo ""
    echo -e "${CYAN}╔═══════════════════════════════════════════════════════════╗${NC}"
    echo -e "${CYAN}║         ${GREEN}ASL${NC} - ${YELLOW}Agentic Linux Setup${NC}                          ║${NC}"
    echo -e "${CYAN}║         One-command setup for agent development           ║${NC}"
    echo -e "${CYAN}╚═══════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo "[INFO] ASL v${VERSION} - Agentic Linux Setup"
}

print_progress() {
    local message="$1"
    local width="${2:-50}"
    local fill=""
    local i
    for ((i = 0; i < width; i++)); do fill+="="; done
    printf '%s\n' "${CYAN}🔄 ${message}${NC} ${fill}"
}

print_success() {
    echo -e "${GREEN}✓${NC} $*"
}

print_error() {
    echo -e "${RED}✗${NC} $*" >&2
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $*"
}

check_requirements() {
    log "INFO" "Checking requirements..."
    local missing=()
    local cmd
    for cmd in curl wget git jq; do
        command -v "$cmd" &> /dev/null || missing+=("$cmd")
    done

    if [ ${#missing[@]} -gt 0 ]; then
        print_error "Missing required commands: ${missing[*]}"
        return 1
    fi
    return 0
}

require_root() {
    if [ "$EUID" -ne 0 ]; then
        print_error "This command requires root privileges. Re-run with sudo:"
        echo "  sudo ./asl.sh $*"
        exit 1
    fi
}

detect_distro() {
    log "INFO" "Detecting distribution..."

    if [ -f /etc/os-release ]; then
        # shellcheck source=/dev/null
        . /etc/os-release
        DISTRO_VERSION="${VERSION_ID:-unknown}"
        case "${ID:-}" in
            ubuntu) DISTRO="ubuntu" ;;
            debian) DISTRO="debian" ;;
            fedora) DISTRO="fedora" ;;
            rhel) DISTRO="redhat" ;;
            centos) DISTRO="centos" ;;
            arch) DISTRO="arch" ;;
            opensuse-tumbleweed|opensuse-leap) DISTRO="opensuse" ;;
            *) DISTRO="${ID:-unknown}" ;;
        esac
    elif [ -f /etc/debian_version ]; then
        DISTRO="debian"
        DISTRO_VERSION="$(cut -d'.' -f1 < /etc/debian_version)"
    elif [ -f /etc/arch-release ]; then
        DISTRO="arch"
    elif [ -f /etc/fedora-release ] || [ -f /etc/redhat-release ]; then
        DISTRO="fedora"
    else
        print_error "Unsupported distribution. Cannot proceed."
        exit 1
    fi

    case "$DISTRO" in
        ubuntu|debian) PACKAGE_MANAGER="apt" ;;
        fedora|redhat|centos) PACKAGE_MANAGER="dnf" ;;
        arch) PACKAGE_MANAGER="pacman" ;;
        opensuse) PACKAGE_MANAGER="zypper" ;;
        *) PACKAGE_MANAGER="" ;;
    esac

    log "INFO" "Detected: ${DISTRO} ${DISTRO_VERSION} (package manager: ${PACKAGE_MANAGER:-none})"
}

load_config() {
    if [ -f "$DEFAULT_CONFIG" ]; then
        # shellcheck source=/dev/null
        source "$DEFAULT_CONFIG"
        log "DEBUG" "Configuration loaded from $DEFAULT_CONFIG"
    fi
}

create_config() {
    mkdir -p "$CONFIG_DIR"
    cat > "$DEFAULT_CONFIG" << 'EOF'
# ASL Configuration File
# Generated by ASL

# Installation Options
INSTALL_GPU=true
INSTALL_DOCKER=true
INSTALL_OPT=false
INSTALL_TOOLS=true
INSTALL_MCP=false
INSTALL_AGENTS=false
INSTALL_SECURITY_TOOLS=false

# Python Environment
PYTHON_VERSION="3.11"
VIRTUAL_ENV_DIR="${HOME}/.asl/env"

# Docker Configuration
DOCKER_ENABLED=true
DOCKER_COMPOSE_ENABLED=true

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
SECRETS_ENCRYPTION="openssl-aes256"

# Cleanup Settings
CLEANUP_DOCKER=true
CLEANUP_PIP=true
CLEANUP_CACHE=true
CLEANUP_LOGS=true
LOG_RETENTION_DAYS=7
EOF
    log "INFO" "Configuration file created at $DEFAULT_CONFIG"
    print_success "Configuration file created at $DEFAULT_CONFIG"
}

backup_config() {
    mkdir -p "$BACKUP_DIR"
    local backup_file
    backup_file="${BACKUP_DIR}/asl.conf.$(date +%Y%m%d_%H%M%S).bak"

    if [ -f "$DEFAULT_CONFIG" ]; then
        cp "$DEFAULT_CONFIG" "$backup_file"
        log "INFO" "Configuration backed up to $backup_file"
    fi
}

# ---------------------------------------------------------------------------
# Help and argument parsing
# ---------------------------------------------------------------------------
show_help() {
    echo ""
    echo -e "${BLUE}ASL${NC} - ${YELLOW}Agentic Linux Setup${NC} v${VERSION}"
    echo ""
    echo -e "${CYAN}Usage:${NC} ./asl.sh [OPTIONS]"
    echo ""
    echo -e "${GREEN}Installation:${NC}"
    echo "  ${BLUE}--install${NC}                          Full installation"
    echo "  ${BLUE}--install --skip gpu${NC}               Skip GPU setup"
    echo "  ${BLUE}--install --skip docker${NC}            Skip Docker setup"
    echo "  ${BLUE}--install --skip opt${NC}               Skip optimization"
    echo "  ${BLUE}--install --skip tools${NC}             Skip dev tools"
    echo "  ${BLUE}--install --skip mcp${NC}               Skip MCP servers"
    echo "  ${BLUE}--install --with-agents${NC}            Install agent frameworks"
    echo "  ${BLUE}--install --with-security-tools${NC}    Install security/pen-testing tools (asks for confirmation)"
    echo ""
    echo -e "${GREEN}Service Management:${NC}"
    echo "  ${BLUE}--service enable${NC}                   Enable llama.cpp systemd service"
    echo "  ${BLUE}--service start${NC}                    Start llama.cpp service"
    echo "  ${BLUE}--service stop${NC}                     Stop llama.cpp service"
    echo "  ${BLUE}--service status${NC}                   Check service status"
    echo "  ${BLUE}--service disable${NC}                  Disable llama.cpp service"
    echo ""
    echo -e "${GREEN}Secrets Management:${NC}"
    echo "  ${BLUE}--secrets rotate${NC}                   Rotate all secrets"
    echo "  ${BLUE}--secrets list${NC}                     List stored secrets"
    echo "  ${BLUE}--secrets backup${NC}                   Backup secrets"
    echo "  ${BLUE}--secrets restore${NC}                  Restore from latest backup"
    echo ""
    echo -e "${GREEN}Maintenance:${NC}"
    echo "  ${BLUE}--cleanup${NC}                          Run full cleanup"
    echo "  ${BLUE}--status${NC}                           Check installation status"
    echo "  ${BLUE}--uninstall${NC}                        Remove everything"
    echo ""
    echo -e "${GREEN}Hardware Optimization:${NC}"
    echo "  ${BLUE}--hardware detect${NC}                  Detect storage hardware type"
    echo "  ${BLUE}--hardware optimize${NC}                Apply hardware-aware optimizations"
    echo "  ${BLUE}--hardware status${NC}                  Show applied hardware optimizations"
    echo ""
    echo -e "${GREEN}Other:${NC}"
    echo "  ${BLUE}--dry-run${NC}                          Preview changes without applying them"
    echo "  ${BLUE}--version${NC}                          Show version number"
    echo "  ${BLUE}--help${NC}                             Show this help message"
    echo ""
    echo -e "${YELLOW}Examples:${NC}"
    echo "  ${BLUE}./asl.sh --install${NC}"
    echo "  ${BLUE}./asl.sh --install --dry-run${NC}"
    echo "  ${BLUE}./asl.sh --install --skip gpu --skip docker${NC}"
    echo "  ${BLUE}./asl.sh --service enable${NC}"
    echo "  ${BLUE}./asl.sh --secrets rotate${NC}"
    echo "  ${BLUE}./asl.sh --cleanup${NC}"
}

confirm_security_tools() {
    echo -e "${YELLOW}⚠ Security tools include penetration testing utilities:${NC}"
    echo "  metasploit, hydra, hashcat, wifite, bettercap, sqlmap, nikto, nuclei, ..."
    echo ""
    if [ ! -t 0 ]; then
        die "--with-security-tools requires an interactive terminal for confirmation"
    fi
    local reply
    read -r -p "  Continue with installation? (y/N): " -n 1 -r reply
    echo ""
    if [[ ! "$reply" =~ ^[Yy]$ ]]; then
        echo "Installation cancelled."
        exit 1
    fi
}

parse_arguments() {
    local args=("$@")
    local i=0
    local arg value

    while [ $i -lt ${#args[@]} ]; do
        arg="${args[$i]}"
        case "$arg" in
            --install)
                INSTALL=true
                ;;
            --skip)
                i=$((i + 1))
                [ $i -lt ${#args[@]} ] || die "--skip requires a value (gpu|docker|opt|tools|mcp|agents)"
                value="${args[$i]}"
                case "$value" in
                    gpu) INSTALL_GPU=false ;;
                    docker) INSTALL_DOCKER=false ;;
                    opt) INSTALL_OPT=false ;;
                    tools) INSTALL_TOOLS=false ;;
                    mcp) INSTALL_MCP=false ;;
                    agents) INSTALL_AGENTS=false ;;
                    *) die "Unknown --skip value: '${value}' (expected gpu|docker|opt|tools|mcp|agents)" ;;
                esac
                ;;
            --with-agents)
                INSTALL_AGENTS=true
                ;;
            --with-security-tools)
                confirm_security_tools
                INSTALL_SECURITY_TOOLS=true
                ;;
            --dry-run)
                DRY_RUN=true
                echo "[WARN] DRY-RUN MODE - no changes will be made"
                ;;
            --service)
                i=$((i + 1))
                [ $i -lt ${#args[@]} ] || die "--service requires a value (enable|start|stop|status|disable)"
                value="${args[$i]}"
                case "$value" in
                    enable|start|stop|status|disable) SERVICE_ACTION="$value" ;;
                    *) die "Unknown --service value: '${value}' (expected enable|start|stop|status|disable)" ;;
                esac
                ;;
            --secrets)
                i=$((i + 1))
                [ $i -lt ${#args[@]} ] || die "--secrets requires a value (rotate|list|backup|restore)"
                value="${args[$i]}"
                case "$value" in
                    rotate|list|backup|restore) SECRETS_ACTION="$value" ;;
                    *) die "Unknown --secrets value: '${value}' (expected rotate|list|backup|restore)" ;;
                esac
                ;;
            --hardware)
                i=$((i + 1))
                [ $i -lt ${#args[@]} ] || die "--hardware requires a value (detect|optimize|status)"
                value="${args[$i]}"
                case "$value" in
                    detect|optimize|status) HARDWARE_ACTION="$value" ;;
                    *) die "Unknown --hardware value: '${value}' (expected detect|optimize|status)" ;;
                esac
                ;;
            --cleanup)
                CLEANUP=true
                ;;
            --status)
                STATUS=true
                ;;
            --uninstall)
                UNINSTALL=true
                ;;
            --version)
                echo "ASL v${VERSION}"
                exit 0
                ;;
            --help)
                show_help
                exit 0
                ;;
            *)
                die "Unknown option: '${arg}'"
                ;;
        esac
        i=$((i + 1))
    done
}

# ---------------------------------------------------------------------------
# Hardware optimization commands
# ---------------------------------------------------------------------------
load_optimize_modules() {
    # The optimize scripts redefine SCRIPT_DIR when sourced (they were
    # originally standalone), so source via ASL_DIR and restore the global.
    local saved_script_dir="$SCRIPT_DIR"
    # shellcheck source=/dev/null
    source "${ASL_DIR}/optimize/optimize_hardware_detect.sh"
    # shellcheck source=/dev/null
    source "${ASL_DIR}/optimize/optimize_filesystem.sh"
    # shellcheck source=/dev/null
    source "${ASL_DIR}/optimize/optimize_kernel.sh"
    SCRIPT_DIR="$saved_script_dir"
}

handle_hardware() {
    load_optimize_modules

    case "$HARDWARE_ACTION" in
        detect)
            echo ""
            echo -e "${CYAN}🔍 Detecting Storage Hardware${NC}"
            echo ""
            detect_all
            ;;
        optimize)
            if [ "$DRY_RUN" = true ]; then
                echo "[DRY-RUN] Would detect hardware and apply filesystem/kernel optimizations"
                echo "[DRY-RUN] Changes would include: I/O scheduler, read-ahead, sysctl parameters"
                echo "[DRY-RUN] No changes were made"
                return 0
            fi
            require_root "--hardware optimize"
            echo ""
            echo -e "${CYAN}⚙️ Applying Hardware-Aware Optimizations${NC}"
            echo ""
            detect_all
            run_filesystem_optimization
            apply_kernel_parameters
            ;;
        status)
            echo ""
            echo -e "${CYAN}📊 Hardware Optimization Status${NC}"
            echo ""
            show_filesystem_optimization_status
            show_kernel_optimization_status
            ;;
    esac
}

# ---------------------------------------------------------------------------
# Installation
# ---------------------------------------------------------------------------
run_installation() {
    local start_time
    start_time="$(date +%s)"

    if [ "$DRY_RUN" = true ]; then
        echo ""
        echo -e "${CYAN}╔═══════════════════════════════════════════════════════════╗${NC}"
        echo -e "${CYAN}║${NC}         ${GREEN}DRY-RUN PREVIEW${NC}                                          ${CYAN}║${NC}"
        echo -e "${CYAN}╚═══════════════════════════════════════════════════════════╝${NC}"
        echo ""
        echo "[DRY-RUN] Would install base system packages..."
        echo "[DRY-RUN] Would install Python environment and AI/ML libraries..."
        [ "$INSTALL_TOOLS" = true ] && echo "[DRY-RUN] Would install development tools..."
        [ "$INSTALL_GPU" = true ] && echo "[DRY-RUN] Would set up GPU/CUDA (if detected)..."
        [ "$INSTALL_DOCKER" = true ] && echo "[DRY-RUN] Would install and configure Docker..."
        [ "$INSTALL_AGENTS" = true ] && echo "[DRY-RUN] Would install agent frameworks..."
        [ "$INSTALL_OPT" = true ] && echo "[DRY-RUN] Would apply hardware optimizations..."
        if [ "$INSTALL_SECURITY_TOOLS" = true ]; then
            echo "[DRY-RUN] Would install security tools (confirmed)..."
        else
            echo "[DRY-RUN] Would skip security tools (INSTALL_SECURITY_TOOLS=false)"
        fi
        maybe_migrate_legacy_state
        echo "[DRY-RUN] Would run pre-install and post-install hooks (if present in ${HOOKS_DIR})"
        echo ""
        echo -e "${GREEN}✓ Dry-run preview complete${NC}"
        echo -e "${GREEN}✓ No changes were made${NC}"
        echo ""
        echo "To perform the actual installation, run:"
        echo "  ${BLUE}sudo ./asl.sh --install${NC}"
        return 0
    fi

    require_root "--install"
    log "INFO" "Starting ASL installation..."
    maybe_migrate_legacy_state
    check_requirements || die "Requirement check failed"
    detect_distro
    validate_environment || print_warning "Environment validation reported issues (continuing)"
    create_directories
    init_hooks

    if ! run_hooks "pre-install"; then
        print_error "Pre-install hook failed; aborting installation"
        return 1
    fi

    [ -f "$DEFAULT_CONFIG" ] || create_config
    backup_config

    install_base_packages
    install_python_env
    install_ai_ml_libs

    if [ "$INSTALL_TOOLS" = true ]; then
        install_dev_tools
    else
        log "INFO" "Skipping development tools (--skip tools)"
    fi

    if [ "$INSTALL_GPU" = true ]; then
        main_gpu_setup || print_warning "GPU setup reported issues (continuing)"
    else
        log "INFO" "Skipping GPU setup (--skip gpu)"
    fi

    if [ "$INSTALL_DOCKER" = true ]; then
        main_docker_setup || print_warning "Docker setup reported issues (continuing)"
    else
        log "INFO" "Skipping Docker setup (--skip docker)"
    fi

    if [ "$INSTALL_AGENTS" = true ]; then
        init_agent_frameworks
    fi

    if [ "$INSTALL_SECURITY_TOOLS" = true ]; then
        install_monitoring_tools
    else
        log "INFO" "Skipping security tools (use --with-security-tools to install)"
    fi

    if [ "$INSTALL_OPT" = true ]; then
        load_optimize_modules
        detect_all
        run_filesystem_optimization
        apply_kernel_parameters
    else
        log "INFO" "Skipping hardware optimization (set INSTALL_OPT=true in config to enable)"
    fi

    if ! run_hooks "post-install"; then
        print_warning "Post-install hook failed (the installation itself completed)"
    fi

    generate_report

    local end_time duration
    end_time="$(date +%s)"
    duration=$((end_time - start_time))

    echo ""
    print_success "ASL installation completed in ${duration} seconds"
    log "INFO" "Installation finished successfully"
}

# ---------------------------------------------------------------------------
# Service management
# ---------------------------------------------------------------------------
run_service() {
    if [ "$DRY_RUN" = true ]; then
        echo "[DRY-RUN] Would run: systemctl operation '${SERVICE_ACTION}' for ${LLAMA_CPP_SERVICE_NAME}"
        echo "[DRY-RUN] No changes were made"
        return 0
    fi

    if [ "$SERVICE_ACTION" != "status" ]; then
        require_root "--service ${SERVICE_ACTION}"
    fi

    case "$SERVICE_ACTION" in
        enable) asl_service create ;;
        start) asl_service start ;;
        stop) asl_service stop ;;
        status) asl_service status ;;
        disable) asl_service disable ;;
        *) die "Unknown service action: ${SERVICE_ACTION}" ;;
    esac
}

# ---------------------------------------------------------------------------
# Secrets management
# ---------------------------------------------------------------------------
run_secrets() {
    case "$SECRETS_ACTION" in
        rotate)
            maybe_migrate_legacy_state
            if [ "$DRY_RUN" = true ]; then
                echo "[DRY-RUN] Would rotate all secrets in ${SECRETS_DIR}"
                echo "[DRY-RUN] No changes were made"
                return 0
            fi
            # Gate on the master key, not just the directory: a migrated
            # (empty) secrets dir still needs key initialization.
            [ -f "$MASTER_KEY_FILE" ] || init_secrets
            rotate_secrets "$SECRETS_DIR" false
            ;;
        list)
            if [ ! -d "$SECRETS_DIR" ] || ! compgen -G "${SECRETS_DIR}/*.enc" > /dev/null; then
                echo "No secrets stored yet."
                return 0
            fi
            list_secrets
            ;;
        backup)
            maybe_migrate_legacy_state
            if [ "$DRY_RUN" = true ]; then
                echo "[DRY-RUN] Would back up secrets from ${SECRETS_DIR}"
                return 0
            fi
            if [ ! -d "$SECRETS_DIR" ] || ! compgen -G "${SECRETS_DIR}/*.enc" > /dev/null; then
                print_error "No secrets to back up (${SECRETS_DIR} is empty)"
                return 1
            fi
            backup_secrets ""
            ;;
        restore)
            maybe_migrate_legacy_state
            if [ "$DRY_RUN" = true ]; then
                echo "[DRY-RUN] Would restore secrets from the latest backup"
                return 0
            fi
            local latest_backup
            latest_backup=""
            local candidate
            for candidate in "${BACKUP_DIR}"/secrets_*.tar.gz; do
                [ -e "$candidate" ] || continue
                if [ -z "$latest_backup" ] || [ "$candidate" -nt "$latest_backup" ]; then
                    latest_backup="$candidate"
                fi
            done
            if [ -z "$latest_backup" ]; then
                print_error "No secrets backup found in ${BACKUP_DIR}"
                return 1
            fi
            restore_secrets "$latest_backup"
            ;;
        *)
            die "Unknown secrets action: ${SECRETS_ACTION}"
            ;;
    esac
}

# ---------------------------------------------------------------------------
# Cleanup
# ---------------------------------------------------------------------------
run_cleanup() {
    if [ "$EUID" -ne 0 ]; then
        print_warning "Not running as root; package cleanup steps will use sudo (if available)"
    fi
    asl_cleanup full
}

# ---------------------------------------------------------------------------
# Status
# ---------------------------------------------------------------------------
show_installation_status() {
    echo ""
    echo -e "${CYAN}📊 ASL Installation Status${NC}"
    echo ""
    echo -e "${BLUE}System:${NC}"
    detect_distro
    echo "  Kernel:       $(uname -r)"
    echo "  Architecture: $(uname -m)"
    echo ""
    echo -e "${BLUE}ASL:${NC}"
    echo "  Version:      ${VERSION}"
    if [ -f "$DEFAULT_CONFIG" ]; then
        echo "  Config:       ${DEFAULT_CONFIG} (exists)"
    else
        echo "  Config:       ${DEFAULT_CONFIG} (not created yet)"
    fi
    echo "  Log file:     ${LOG_FILE}"
    echo ""
    echo -e "${BLUE}Components:${NC}"
    local cmd
    for cmd in python3 pip3 git docker nvidia-smi; do
        if command -v "$cmd" &> /dev/null; then
            echo "  ${cmd}: installed"
        else
            echo "  ${cmd}: not found"
        fi
    done
    local dir
    for dir in "$CONFIG_DIR" "$STATE_DIR" "$DATA_DIR"; do
        if [ -d "$dir" ]; then
            echo "  ${dir}: present"
        fi
    done
    if [ -d "$LEGACY_ASL_DIR" ]; then
        echo "  ${LEGACY_ASL_DIR}: legacy data present (migrates on install/secrets use)"
    fi
    if [ -d "$SECRETS_DIR" ]; then
        local secret_count
        secret_count="$(find "$SECRETS_DIR" -name '*.enc' 2>/dev/null | wc -l)"
        echo "  Secrets:    ${secret_count} stored"
    fi
    echo ""
    echo -e "${BLUE}Service (${LLAMA_CPP_SERVICE_NAME}):${NC}"
    if command -v systemctl &> /dev/null && [ -f "/etc/systemd/system/${LLAMA_CPP_SERVICE_NAME}.service" ]; then
        echo "  Unit file:  installed"
        if systemctl is-active "${LLAMA_CPP_SERVICE_NAME}.service" &> /dev/null; then
            echo "  State:      running"
        else
            echo "  State:      not running"
        fi
    else
        echo "  Unit file:  not installed"
    fi
    echo ""
}

# ---------------------------------------------------------------------------
# Uninstall
# ---------------------------------------------------------------------------
run_uninstall() {
    if [ "$DRY_RUN" = true ]; then
        echo "[DRY-RUN] Would stop/disable and remove the ${LLAMA_CPP_SERVICE_NAME} systemd service"
        echo "[DRY-RUN] Would remove ${DATA_DIR} (env, models, secrets) and ${BACKUP_DIR}"
        [ -d "$LEGACY_ASL_DIR" ] && echo "[DRY-RUN] Would remove legacy ${LEGACY_ASL_DIR}"
        echo "[DRY-RUN] Would keep ${CONFIG_DIR} (edit or remove it manually)"
        echo "[DRY-RUN] No changes were made"
        return 0
    fi

    require_root "--uninstall"

    if [ ! -t 0 ]; then
        die "--uninstall requires an interactive terminal for confirmation"
    fi

    local reply
    echo -e "${YELLOW}⚠ This will remove ASL components from this system.${NC}"
    read -r -p "  Continue with uninstall? (y/N): " -n 1 -r reply
    echo ""
    if [[ ! "$reply" =~ ^[Yy]$ ]]; then
        echo "Uninstall cancelled."
        return 0
    fi

    # Stop and remove the llama.cpp service if present
    if command -v systemctl &> /dev/null && [ -f "/etc/systemd/system/${LLAMA_CPP_SERVICE_NAME}.service" ]; then
        systemctl stop "${LLAMA_CPP_SERVICE_NAME}.service" 2>/dev/null || true
        systemctl disable "${LLAMA_CPP_SERVICE_NAME}.service" 2>/dev/null || true
        rm -f "/etc/systemd/system/${LLAMA_CPP_SERVICE_NAME}.service"
        systemctl daemon-reload
        log "INFO" "Removed ${LLAMA_CPP_SERVICE_NAME} systemd service"
    fi

    # Remove ASL user data (with a second confirmation)
    local data_dirs=()
    [ -d "$DATA_DIR" ] && data_dirs+=("$DATA_DIR")
    [ -d "$BACKUP_DIR" ] && data_dirs+=("$BACKUP_DIR")
    [ -d "$LEGACY_ASL_DIR" ] && data_dirs+=("$LEGACY_ASL_DIR")

    if [ "${#data_dirs[@]}" -gt 0 ]; then
        read -r -p "  Also remove ASL data (${data_dirs[*]})? (y/N): " -n 1 -r reply
        echo ""
        if [[ "$reply" =~ ^[Yy]$ ]]; then
            local d
            for d in "${data_dirs[@]}"; do
                rm -rf "$d"
                log "INFO" "Removed ${d}"
            done
        else
            log "INFO" "Kept ASL data (${data_dirs[*]})"
        fi
    fi
    echo "  Note: configuration kept in ${CONFIG_DIR}; remove it manually if desired."

    echo ""
    print_success "Uninstall complete. System packages were NOT removed."
    log "INFO" "Uninstall finished"
}

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------
ensure_dirs() {
    mkdir -p "$STATE_DIR" "$BACKUP_DIR"
    chmod 700 "$BACKUP_DIR" 2>/dev/null || true
}

# Migrate data from the legacy ~/.asl layout to the XDG directories.
# Each legacy entry (secrets, env, models, backups) is moved to its new
# location; entries whose target already exists are left in place with a
# warning. The legacy directory is removed only when it ends up empty.
migrate_legacy_state() {
    [ -d "$LEGACY_ASL_DIR" ] || return 0

    local entry src dest
    for entry in secrets env models backups; do
        src="${LEGACY_ASL_DIR}/${entry}"
        [ -e "$src" ] || continue
        case "$entry" in
            secrets) dest="${DATA_DIR}/secrets" ;;
            env)     dest="${DATA_DIR}/env" ;;
            models)  dest="${DATA_DIR}/models" ;;
            backups) dest="${BACKUP_DIR}" ;;
        esac
        if [ -e "$dest" ]; then
            # ensure_dirs may have created an empty target already; replace
            # it, but never touch a target that holds data.
            if [ -d "$dest" ] \
                && [ -z "$(find "$dest" -mindepth 1 -maxdepth 1 -print -quit 2>/dev/null)" ] \
                && rmdir "$dest" 2>/dev/null; then
                : # empty target replaced
            else
                print_warning "Legacy ${src} not migrated: ${dest} already exists and is not empty"
                continue
            fi
        fi
        mkdir -p "$(dirname "$dest")"
        if mv "$src" "$dest" 2>/dev/null; then
            log "INFO" "Migrated legacy ${src} -> ${dest}"
        else
            print_warning "Failed to migrate ${src}; leaving it in place"
        fi
    done

    if rmdir "$LEGACY_ASL_DIR" 2>/dev/null; then
        log "INFO" "Removed empty legacy directory ${LEGACY_ASL_DIR}"
    fi
}

# Migration entry point for stateful commands: previews under --dry-run.
maybe_migrate_legacy_state() {
    [ -d "$LEGACY_ASL_DIR" ] || return 0
    if [ "$DRY_RUN" = true ]; then
        echo "[DRY-RUN] Would migrate legacy ${LEGACY_ASL_DIR} to XDG directories"
        return 0
    fi
    migrate_legacy_state
}

main() {
    load_config
    parse_arguments "$@"

    # No command specified: show help rather than guessing (safer default)
    if [ "$INSTALL" = false ] && [ -z "$SERVICE_ACTION" ] && [ -z "$SECRETS_ACTION" ] && \
       [ -z "$HARDWARE_ACTION" ] && [ "$CLEANUP" = false ] && [ "$STATUS" = false ] && \
       [ "$UNINSTALL" = false ]; then
        show_help
        echo ""
        echo -e "${YELLOW}No command specified.${NC} Run './asl.sh --help' to see available options."
        exit 1
    fi

    ensure_dirs
    echo_banner

    if [ -n "$HARDWARE_ACTION" ]; then handle_hardware; exit 0; fi
    if [ "$INSTALL" = true ]; then run_installation; exit 0; fi
    if [ -n "$SERVICE_ACTION" ]; then run_service; exit 0; fi
    if [ -n "$SECRETS_ACTION" ]; then run_secrets; exit 0; fi
    if [ "$CLEANUP" = true ]; then run_cleanup; exit 0; fi
    if [ "$STATUS" = true ]; then show_installation_status; exit 0; fi
    if [ "$UNINSTALL" = true ]; then run_uninstall; exit 0; fi
}

main "$@"
