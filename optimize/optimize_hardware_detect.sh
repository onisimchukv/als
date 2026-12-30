#!/bin/bash
# optimize/optimize_hardware_detect.sh
# Hardware detection and adaptive optimization functions for ASL
# This module detects storage hardware and applies appropriate optimizations

set -euo pipefail

# Source parent directory for shared functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/../shared/common_functions.sh"

# Logging functions
log_optimization() {
    local level="$1"
    local message="$2"
    local timestamp
    timestamp="$(date '+%Y-%m-%d %H:%M:%S')"
    echo "[$timestamp] [OPTIMIZE] [$level] $message" | tee -a "${LOG_FILE:-/var/log/asl.log}"
}

# List candidate block device names (sd*, nvme*), one per line.
# Device names under /sys/block are kernel-controlled (no spaces or glob
# characters), so a glob loop here is safe and avoids parsing `ls`.
list_block_devices() {
    local path name
    for path in /sys/block/*; do
        [ -d "$path" ] || continue
        name="${path##*/}"
        case "$name" in
            sd*|nvme*) echo "$name" ;;
        esac
    done
    return 0
}

# Storage type detection
# Returns: "nvme", "ssd_sata", or "hdd"
detect_storage_type() {
    local device="${1:-$(list_block_devices | head -1)}"
    
    if [[ -z "$device" ]]; then
        echo "unknown"
        return 1
    fi
    
    # Check if rotational (HDD) or non-rotational (SSD)
    local rotational
    rotational=$(cat "/sys/block/${device}/queue/rotational" 2>/dev/null || echo "0")
    
    if [[ "$rotational" == "1" ]]; then
        echo "hdd"
    else
        # Check if NVMe
        if [[ -d "/sys/block/${device}/device/nvme_core" ]] || grep -q "NVMe" "/sys/block/${device}/device/model" 2>/dev/null; then
            echo "nvme"
        else
            echo "ssd_sata"
        fi
    fi
}

# Get detailed storage information
get_storage_info() {
    local device="${1:-$(list_block_devices | head -1)}"
    
    if [[ -z "$device" ]]; then
        echo "No storage devices found"
        return 1
    fi
    
    echo "Device: $device"
    
    # Storage type
    local storage_type
    storage_type=$(detect_storage_type "$device")
    echo "Type: $storage_type"
    
    # Model
    if [[ -f "/sys/block/${device}/device/model" ]]; then
        local model
        model=$(cat "/sys/block/${device}/device/model" 2>/dev/null || echo "unknown")
        echo "Model: $model"
    fi
    
    # Serial
    if [[ -f "/sys/block/${device}/device/serial" ]]; then
        local serial
        serial=$(cat "/sys/block/${device}/device/serial" 2>/dev/null || echo "unknown")
        echo "Serial: ${serial:0:16}..."
    fi
    
    # Capacity
    if [[ -f "/sys/block/${device}/size" ]]; then
        local size
        size=$(cat "/sys/block/${device}/size" 2>/dev/null || echo "0")
        echo "Size: $((size * 512)) bytes"
    fi
    
    # Queue depth
    if [[ -f "/sys/block/${device}/queue/nr_requests" ]]; then
        local nr_requests
        nr_requests=$(cat "/sys/block/${device}/queue/nr_requests" 2>/dev/null || echo "0")
        echo "Max Queue Depth: $nr_requests"
    fi
    
    # Read ahead
    if [[ -f "/sys/block/${device}/queue/read_ahead_kb" ]]; then
        local read_ahead
        read_ahead=$(cat "/sys/block/${device}/queue/read_ahead_kb" 2>/dev/null || echo "0")
        echo "Read Ahead: ${read_ahead} KB"
    fi
    
    # I/O Scheduler
    if [[ -f "/sys/block/${device}/queue/scheduler" ]]; then
        local scheduler
        scheduler=$(cat "/sys/block/${device}/queue/scheduler" 2>/dev/null || echo "none")
        echo "I/O Scheduler: $(echo "$scheduler" | head -1 | tr -d '():')"
    fi
    
    # TRIM support
    if fstrim --verify 2>/dev/null; then
        echo "TRIM Support: Supported"
    else
        echo "TRIM Support: Unknown"
    fi
    
    # Rotational check
    if [[ -f "/sys/block/${device}/queue/rotational" ]]; then
        local rotational
        rotational=$(cat "/sys/block/${device}/queue/rotational" 2>/dev/null || echo "0")
        echo "Rotational: $([[ "$rotational" == "1" ]] && echo "Yes" || echo "No")"
    fi
}

# Detect all storage devices
detect_all_storage() {
    echo "=== Storage Device Detection ==="
    echo ""
    
    for device in $(list_block_devices | sort); do
        echo "--- Device: $device ---"
        get_storage_info "$device"
        echo ""
    done
}

# Detect I/O scheduler
detect_io_scheduler() {
    local device="${1:-$(list_block_devices | head -1)}"
    
    if [[ -f "/sys/block/${device}/queue/scheduler" ]]; then
        cat "/sys/block/${device}/queue/scheduler" 2>/dev/null || echo "unknown"
    else
        echo "unknown"
    fi
}

# Detect available I/O schedulers
detect_available_schedulers() {
    local device="${1:-$(list_block_devices | head -1)}"
    
    if [[ -f "/sys/block/${device}/queue/scheduler" ]]; then
        tr -d '\n' < "/sys/block/${device}/queue/scheduler" 2>/dev/null || echo "none"
    else
        echo "unknown"
    fi
}

# Detect TRIM/discard support
detect_trim_support() {
    local device="${1:-$(list_block_devices | head -1)}"
    local mount_point="/sys/block/${device}/device/mounts"
    
    # Check mount options
    if [[ -f "$mount_point" ]]; then
        local mounts
        mounts=$(cat "$mount_point" 2>/dev/null)
        if [[ -n "$mounts" ]]; then
            for mount in $mounts; do
                if mount | grep -q "^${mount} " && grep -q "discard" < <(mount | grep "^${mount} "); then
                    echo "enabled"
                    return 0
                fi
            done
        fi
    fi
    
    # Check fstrim
    if fstrim --verify 2>/dev/null; then
        echo "supported"
    else
        echo "unsupported"
    fi
}

# Detect kernel parameters
detect_kernel_params() {
    echo "=== Kernel Parameters ==="
    echo ""
    
    echo "vm.swappiness: $(sysctl vm.swappiness 2>/dev/null | awk '{print $3}' || echo 'unknown')"
    echo "vm.vfs_cache_pressure: $(sysctl vm.vfs_cache_pressure 2>/dev/null | awk '{print $3}' || echo 'unknown')"
    echo "vm.dirty_ratio: $(sysctl vm.dirty_ratio 2>/dev/null | awk '{print $3}' || echo 'unknown')"
    echo "vm.dirty_background_ratio: $(sysctl vm.dirty_background_ratio 2>/dev/null | awk '{print $3}' || echo 'unknown')"
    echo "net.core.netdev_max_backlog: $(sysctl net.core.netdev_max_backlog 2>/dev/null | awk '{print $3}' || echo 'unknown')"
}

# Main detection report
detect_all() {
    echo "========================================"
    echo "ASL Hardware Detection Report"
    echo "Generated: $(date)"
    echo "========================================"
    echo ""
    
    detect_all_storage
    echo ""
    detect_kernel_params
    echo ""
    
    echo "========================================"
    echo "Summary"
    echo "========================================"
    
    # Count storage types
    local nvme_count=0
    local sata_count=0
    local hdd_count=0
    
    for device in $(list_block_devices); do
        local type
        type=$(detect_storage_type "$device")
        case "$type" in
            nvme) nvme_count=$((nvme_count + 1)) ;;
            ssd_sata) sata_count=$((sata_count + 1)) ;;
            hdd) hdd_count=$((hdd_count + 1)) ;;
        esac
    done
    
    echo "NVMe Devices: $nvme_count"
    echo "SATA SSD Devices: $sata_count"
    echo "HDD Devices: $hdd_count"
    echo ""
    echo "========================================"
}
