#!/bin/bash
# ASL - Setup Functions
# Handles initialization, validation, and helper functions
#
# Library module: sourced by asl.sh. Do not execute directly.
# Globals (ASL_DIR, DEFAULT_CONFIG, BACKUP_DIR, LOG_FILE, SECRETS_DIR,
# HOOKS_DIR, CONFIG_DIR, log, print_*) are provided by asl.sh.

# Logging wrapper with setup-specific context
log_setup() {
    local level="$1"
    shift
    local message="$*"
    
    case "$level" in
        DEBUG)
            if [ "$LOG_LEVEL" = "DEBUG" ]; then
                log "DEBUG" "[SETUP] ${message}"
            fi
            ;;
        INFO)
            log "INFO" "[SETUP] ${message}"
            ;;
        WARN)
            log "WARN" "[SETUP] ${message}"
            ;;
        ERROR)
            log "ERROR" "[SETUP] ${message}"
            ;;
    esac
}

# Validate environment before setup
validate_environment() {
    local errors=()
    
    # Check disk space (minimum 2GB for basic setup; requires bc if present)
    if command -v bc &> /dev/null; then
        local available_space
        available_space="$(df -BG "${ASL_DIR}" | awk 'NR==2 {print $4}' | tr -d 'G')"
        if (( $(echo "$available_space < 2" | bc -l) )); then
            errors+=("Insufficient disk space: ${available_space}GB available (minimum 2GB required)")
        fi
    else
        log_setup "WARN" "bc not found, skipping disk space check"
    fi
    
    # Check memory (minimum 2GB RAM)
    local mem_available
    mem_available="$(free -g | awk '/^Mem:/ {print $7}')"
    if [ -n "$mem_available" ] && (( mem_available < 2 )); then
        errors+=("Insufficient memory: ${mem_available}GB available (minimum 2GB recommended)")
    fi
    
    if [ ${#errors[@]} -gt 0 ]; then
        log_setup "ERROR" "Environment validation failed:"
        for error in "${errors[@]}"; do
            log_setup "ERROR" "  - $error"
        done
        return 1
    fi
    
    log_setup "INFO" "Environment validation passed"
    return 0
}

# Create necessary directories
create_directories() {
    log_setup "INFO" "Creating directory structure..."
    
    local dirs=(
        "${ASL_DIR}/setup"
        "${ASL_DIR}/install"
        "${ASL_DIR}/secrets"
        "${ASL_DIR}/services"
        "${ASL_DIR}/agents"
        "${ASL_DIR}/cleanup"
        "${ASL_DIR}/tools_config"
        "${ASL_DIR}/hooks"
        "${ASL_DIR}/examples"
        "${ASL_DIR}/backups"
        "${ASL_DIR}/docs"
        "${ASL_DIR}/bin"
        "${HOME}/.asl"
        "${HOME}/.asl/env"
        "${SECRETS_DIR}"
        "${CONFIG_DIR}"
    )
    
    for dir in "${dirs[@]}"; do
        if [ ! -d "$dir" ]; then
            mkdir -p "$dir"
            log_setup "INFO" "Created directory: $dir"
        fi
    done
    
    # Set permissions
    chmod 755 "${ASL_DIR}"
    chmod 700 "${HOME}/.asl"
    chmod 700 "${SECRETS_DIR}"
    chmod 755 "${CONFIG_DIR}"
    
    log_setup "INFO" "Directory structure created successfully"
}

# Initialize hooks directory with default hooks
init_hooks() {
    log_setup "INFO" "Initializing hooks..."
    
    mkdir -p "${HOOKS_DIR}"
    
    # Create pre-install hook
    if [ ! -f "${HOOKS_DIR}/pre-install" ]; then
        cat > "${HOOKS_DIR}/pre-install" << 'EOF'
#!/bin/bash
# Pre-installation hook
# Run any preparatory steps here

set -euo pipefail

echo "[HOOK] Pre-installation checks..."

# Check for existing installations
if command -v autoGen &> /dev/null; then
    echo "[HOOK] AutoGen already installed"
fi

# NOTE: deliberately no process cleanup here. A pattern like
# pkill -f "asl.sh" would also match the running installer (this hook is
# its child process) and kill the installation mid-run.

exit 0
EOF
        chmod +x "${HOOKS_DIR}/pre-install"
    fi
    
    # Create post-install hook
    if [ ! -f "${HOOKS_DIR}/post-install" ]; then
        cat > "${HOOKS_DIR}/post-install" << 'EOF'
#!/bin/bash
# Post-installation hook
# Run any finalization steps here

set -euo pipefail

echo "[HOOK] Post-installation steps..."

# Create user configuration (CONFIG_DIR is exported by the hook runner)
mkdir -p "${CONFIG_DIR:-${HOME}/.config/asl}"

# Add to PATH
if [ -d "${ASL_DIR}/bin" ]; then
    if ! grep -q "${ASL_DIR}/bin" ~/.bashrc 2>/dev/null; then
        echo "export PATH=\"${ASL_DIR}/bin:\$PATH\"" >> ~/.bashrc
    fi
fi

echo "[HOOK] Installation completed"

exit 0
EOF
        chmod +x "${HOOKS_DIR}/post-install"
    fi
    
    log_setup "INFO" "Hooks initialized"
}

# Run a lifecycle hook (pre-install or post-install) if it exists.
# Usage: run_hooks <phase>
# Returns: 0 if the hook ran successfully or is absent; the hook's exit
# code otherwise. Context variables (ASL_DIR, CONFIG_DIR, STATE_DIR,
# DATA_DIR, LOG_FILE) are exported into the hook's environment.
run_hooks() {
    local phase="$1"
    local hook="${HOOKS_DIR}/${phase}"

    if [ ! -f "$hook" ]; then
        log_setup "DEBUG" "No ${phase} hook found; skipping"
        return 0
    fi

    if [ "$DRY_RUN" = true ]; then
        echo "[DRY-RUN] Would run hook: ${hook}"
        return 0
    fi

    if [ ! -x "$hook" ]; then
        chmod +x "$hook" 2>/dev/null || true
    fi

    log_setup "INFO" "Running ${phase} hook..."
    local rc=0
    ASL_DIR="$ASL_DIR" CONFIG_DIR="$CONFIG_DIR" STATE_DIR="$STATE_DIR" \
        DATA_DIR="$DATA_DIR" LOG_FILE="$LOG_FILE" "$hook" || rc=$?

    if [ "$rc" -ne 0 ]; then
        log_setup "ERROR" "${phase} hook failed with exit code ${rc}"
        return "$rc"
    fi

    log_setup "INFO" "${phase} hook completed"
    return 0
}

# Validate configuration
validate_config() {
    log_setup "INFO" "Validating configuration..."
    
    if [ ! -f "$DEFAULT_CONFIG" ]; then
        log_setup "WARN" "No configuration file found. Creating default configuration."
        create_config
        return 0
    fi
    
    # Check for required variables
    local required_vars=(
        "DISTRO"
        "PACKAGE_MANAGER"
    )
    
    for var in "${required_vars[@]}"; do
        if [ -z "${!var:-}" ]; then
            log_setup "ERROR" "Required variable $var is not set"
            return 1
        fi
    done
    
    log_setup "INFO" "Configuration validation passed"
    return 0
}

# Backup current configuration
backup_current_config() {
    local backup_file
    backup_file="${BACKUP_DIR}/asl.conf.$(date +%Y%m%d_%H%M%S).bak"
    
    if [ -f "$DEFAULT_CONFIG" ]; then
        cp "$DEFAULT_CONFIG" "$backup_file"
        log_setup "INFO" "Configuration backed up to $backup_file"
        echo -e "${GREEN}✓${NC} Configuration backed up to $backup_file"
    fi
    
    # Backup secrets if they exist
    if [ -d "$SECRETS_DIR" ] && [ "$(ls -A "$SECRETS_DIR" 2>/dev/null)" ]; then
        local secrets_backup
        secrets_backup="${BACKUP_DIR}/secrets.$(date +%Y%m%d_%H%M%S).tar.gz"
        tar -czf "$secrets_backup" -C "${HOME}" ".asl/secrets" 2>/dev/null || true
        log_setup "INFO" "Secrets backed up to $secrets_backup"
    fi
}

# Check system compatibility
check_compatibility() {
    log_setup "INFO" "Checking system compatibility..."
    
    local compatibility_issues=()
    
    # Check kernel version (minimum 5.4 for GPU support)
    local kernel_version
    kernel_version="$(uname -r | cut -d'-' -f1)"
    local kernel_major
    kernel_major="$(echo "$kernel_version" | cut -d'.' -f1)"
    local kernel_minor
    kernel_minor="$(echo "$kernel_version" | cut -d'.' -f2)"
    if [ "$kernel_major" -lt 5 ] || { [ "$kernel_major" -eq 5 ] && [ "$kernel_minor" -lt 4 ]; }; then
        compatibility_issues+=("Kernel version $kernel_version may have limited GPU support (minimum 5.4 recommended)")
    fi
    
    # Check for required kernel modules
    if ! modprobe -n nvidia 2>/dev/null; then
        log_setup "INFO" "NVIDIA kernel module not found (expected if no GPU)"
    fi
    
    if [ ${#compatibility_issues[@]} -gt 0 ]; then
        log_setup "WARN" "Compatibility warnings:"
        for issue in "${compatibility_issues[@]}"; do
            log_setup "WARN" "  - $issue"
        done
    fi
    
    log_setup "INFO" "Compatibility check completed"
    return 0
}

# Apply configuration changes
apply_config_changes() {
    local section="$1"
    shift
    
    log_setup "INFO" "Applying configuration changes for: $section"
    
    # This function can be extended to handle different configuration sections
    # For now, it's a placeholder
}

# Cleanup before installation
pre_install_cleanup() {
    log_setup "INFO" "Running pre-installation cleanup..."
    
    local cleanup_items=()
    
    # Remove stale ASL backups
    if [ -d "$BACKUP_DIR" ]; then
        local stale_backups
        stale_backups="$(find "$BACKUP_DIR" -name "*.bak" -mtime +30 2>/dev/null | wc -l)"
        if [ "$stale_backups" -gt 0 ]; then
            rm -f "$BACKUP_DIR"/*.{bak,tar.gz} 2>/dev/null || true
            log_setup "INFO" "Removed $stale_backups stale backup files"
        fi
    fi
    
    # Clean up old logs
    if [ -f "$LOG_FILE" ]; then
        local log_size
        log_size="$(du -h "$LOG_FILE" | cut -f1)"
        if [ "${log_size: -1}" = "G" ] || [ "${log_size: -1}" = "M" ] && (( $(echo "$log_size > 100" | bc -l) )); then
            mv "$LOG_FILE" "${LOG_FILE}.$(date +%Y%m%d_%H%M%S)"
            log_setup "INFO" "Rotated log file"
        fi
    fi
    
    log_setup "INFO" "Pre-installation cleanup completed"
}

# Generate installation report
generate_report() {
    local report_file
    report_file="${BACKUP_DIR}/installation_report.$(date +%Y%m%d_%H%M%S).txt"
    
    cat > "$report_file" << EOF
ASL Installation Report
=======================
Date: $(date)
Hostname: $(hostname)
Kernel: $(uname -r)
Architecture: $(uname -m)
Distribution: ${DISTRO}
Package Manager: ${PACKAGE_MANAGER}

Installation Options:
- GPU Setup: ${INSTALL_GPU}
- Docker Setup: ${INSTALL_DOCKER}
- Optimization: ${INSTALL_OPT}
- Dev Tools: ${INSTALL_TOOLS}
- MCP Servers: ${INSTALL_MCP}
- Agent Frameworks: ${INSTALL_AGENTS}

System Resources:
- CPU: $(nproc) cores
- Memory: $(free -h | awk '/^Mem:/ {print $2}')
- Disk: $(df -h / | awk 'NR==2 {print $3 "/" $2}')

EOF
    
    echo "Report saved to: $report_file"
    log_setup "INFO" "Installation report generated: $report_file"
}
