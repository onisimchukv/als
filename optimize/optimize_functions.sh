#!/bin/bash
# optimize/optimize_functions.sh
# Core optimization functions for ASL
# Provides shared utilities for filesystem and kernel optimization

set -euo pipefail

# Source parent directory for shared functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../shared/common_functions.sh"

# Logging functions
log_optimization() {
    local level="$1"
    local message="$2"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[$timestamp] [OPTIMIZE] [$level] $message" | tee -a "${LOG_FILE:-/var/log/asl.log}"
}

# Create backup of current settings
create_backup() {
    local backup_dir="${1:-/root/.asl/optimization-backups}"
    local timestamp=$(date '+%Y%m%d_%H%M%S')
    local backup_path="${backup_dir}/backup_${timestamp}"
    
    log_optimization "INFO" "Creating backup at $backup_path..."
    
    mkdir -p "$backup_path"
    
    # Backup sysctl settings
    if command -v sysctl &>/dev/null; then
        sysctl > "${backup_path}/sysctl.txt" 2>/dev/null || true
    fi
    
    # Backup mount options
    mount > "${backup_path}/mounts.txt" 2>/dev/null || true
    
    # Backup I/O schedulers
    for device in $(ls /sys/block 2>/dev/null | grep -E '^sd|^nvme'); do
        if [[ -f "/sys/block/${device}/queue/scheduler" ]]; then
            cat "/sys/block/${device}/queue/scheduler" > "${backup_path}/${device}_scheduler.txt" 2>/dev/null || true
        fi
    done
    
    log_optimization "INFO" "Backup created at $backup_path"
    echo "$backup_path"
}

# Restore backup
restore_backup() {
    local backup_path="$1"
    
    if [[ ! -d "$backup_path" ]]; then
        log_optimization "ERROR" "Backup not found: $backup_path"
        return 1
    fi
    
    log_optimization "INFO" "Restoring backup from $backup_path..."
    
    # Restore sysctl settings
    if [[ -f "${backup_path}/sysctl.txt" ]]; then
        sysctl --load="${backup_path}/sysctl.txt" 2>/dev/null || {
            log_optimization "WARN" "Could not load sysctl settings"
        }
    fi
    
    # Restore mount options (requires remount)
    if [[ -f "${backup_path}/mounts.txt" ]]; then
        log_optimization "INFO" "Mount options would be restored here (requires reboot or manual remount)"
    fi
    
    log_optimization "INFO" "Backup restoration complete"
}

# Check if optimization is supported
check_optimization_support() {
    local optimization="$1"
    
    case "$optimization" in
        noatime)
            if mount | grep -q "noatime"; then
                echo "supported"
            else
                echo "unsupported"
            fi
            ;;
        discard)
            if fstrim --verify 2>/dev/null; then
                echo "supported"
            else
                echo "unsupported"
            fi
            ;;
        scheduler)
            local device
            device=$(ls /sys/block 2>/dev/null | grep -E '^sd|^nvme' | head -1)
            if [[ -f "/sys/block/${device}/queue/scheduler" ]]; then
                echo "supported"
            else
                echo "unsupported"
            fi
            ;;
        queue_depth)
            local device
            device=$(ls /sys/block 2>/dev/null | grep -E '^sd|^nvme' | head -1)
            if [[ -f "/sys/block/${device}/queue/nr_requests" ]]; then
                echo "supported"
            else
                echo "unsupported"
            fi
            ;;
        *)
            echo "unknown"
            ;;
    esac
}

# Get optimization status
get_optimization_status() {
    local optimization="$1"
    
    case "$optimization" in
        noatime)
            if mount | grep -q "noatime"; then
                echo "enabled"
            else
                echo "disabled"
            fi
            ;;
        discard)
            if mount | grep -q "discard"; then
                echo "enabled"
            else
                echo "disabled"
            fi
            ;;
        *)
            echo "unknown"
            ;;
    esac
}

# Validate optimization parameters
validate_optimization_params() {
    local optimization="$1"
    local params="$2"
    
    case "$optimization" in
        scheduler)
            # Validate scheduler name
            local device
            device=$(ls /sys/block 2>/dev/null | grep -E '^sd|^nvme' | head -1)
            if [[ -f "/sys/block/${device}/queue/scheduler" ]]; then
                local available
                available=$(cat "/sys/block/${device}/queue/scheduler" 2>/dev/null | tr -d '():' | tr ' ' '\n' | grep -v '^>' | grep -v '^$')
                
                if echo "$available" | grep -q "^${params}$"; then
                    echo "valid"
                else
                    echo "invalid"
                fi
            else
                echo "unsupported"
            fi
            ;;
        queue_depth)
            # Validate queue depth (positive integer)
            if [[ "$params" =~ ^[0-9]+$ ]] && [[ "$params" -gt 0 ]]; then
                echo "valid"
            else
                echo "invalid"
            fi
            ;;
        read_ahead)
            # Validate read ahead (positive integer)
            if [[ "$params" =~ ^[0-9]+$ ]] && [[ "$params" -gt 0 ]]; then
                echo "valid"
            else
                echo "invalid"
            fi
            ;;
        *)
            echo "unknown"
            ;;
    esac
}

# Log optimization result
log_optimization_result() {
    local optimization="$1"
    local result="$2"
    local device="${3:-unknown}"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    local message
    case "$result" in
        success)
            message="Successfully applied $optimization on $device"
            ;;
        failure)
            message="Failed to apply $optimization on $device"
            ;;
        skipped)
            message="Skipped $optimization on $device (not applicable)"
            ;;
        unsupported)
            message="Skipped $optimization on $device (not supported)"
            ;;
        *)
            message="$optimization on $device: $result"
            ;;
    esac
    
    echo "[$timestamp] [OPTIMIZE] [RESULT] $message" | tee -a "${LOG_FILE:-/var/log/asl.log}"
}

# Safe parameter setting
safe_set_param() {
    local param="$1"
    local value="$2"
    
    if [[ -w "$param" ]]; then
        echo "$value" | sudo tee "$param" >/dev/null 2>&1 && {
            log_optimization "INFO" "Successfully set $param=$value"
            return 0
        }
    else
        log_optimization "WARN" "Cannot set $param (permission denied)"
        return 1
    fi
}

# Get available schedulers
get_available_schedulers() {
    local device="${1:-$(ls /sys/block 2>/dev/null | grep -E '^sd|^nvme' | head -1)}"
    
    if [[ -f "/sys/block/${device}/queue/scheduler" ]]; then
        cat "/sys/block/${device}/queue/scheduler" 2>/dev/null | tr -d '():' | tr ' ' '\n' | grep -v '^>' | grep -v '^$' || echo "none"
    else
        echo "none"
    fi
}
