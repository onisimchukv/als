#!/bin/bash
# optimize/optimize_filesystem.sh
# Hardware-aware filesystem optimization functions for ASL
# Adapts optimizations based on detected storage hardware

set -euo pipefail

# Source parent directory for shared functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/optimize_hardware_detect.sh"
source "${SCRIPT_DIR}/../shared/common_functions.sh"

# Logging functions
log_optimization() {
    local level="$1"
    local message="$2"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[$timestamp] [OPTIMIZE] [$level] $message" | tee -a "${LOG_FILE:-/var/log/asl.log}"
}

# Enable noatime mount option
enable_noatime() {
    log_optimization "INFO" "Checking noatime optimization..."
    
    if ! mount | grep -q "noatime"; then
        log_optimization "INFO" "Enabling noatime on root filesystem..."
        
        # Get current mount options
        local current_opts
        current_opts=$(mount | grep "^/dev.* on / " | awk '{print $3}')
        
        # Add noatime if not present
        if ! echo "$current_opts" | grep -q "noatime"; then
            # Remount with noatime
            mount -o remount,noatime / 2>/dev/null && {
                log_optimization "INFO" "Successfully enabled noatime"
                return 0
            }
        fi
    fi
    
    log_optimization "INFO" "noatime already enabled or not applicable"
}

# Enable discard (TRIM) support
enable_trim_support() {
    log_optimization "INFO" "Checking TRIM support..."
    
    if detect_trim_support | grep -q "enabled"; then
        log_optimization "INFO" "TRIM already enabled on mounted filesystems"
        return 0
    elif detect_trim_support | grep -q "supported"; then
        log_optimization "INFO" "TRIM supported, enabling on root filesystem..."
        
        # Get current mount options
        local current_opts
        current_opts=$(mount | grep "^/dev.* on / " | awk '{print $3}')
        
        # Add discard if not present
        if ! echo "$current_opts" | grep -q "discard"; then
            # Remount with discard
            if mount -o remount,discard / >/dev/null 2>&1; then
                log_optimization "INFO" "Successfully enabled TRIM/discard"
            else
                log_optimization "WARN" "Cannot enable TRIM/discard (requires root privileges)"
            fi
        fi
    else
        log_optimization "WARN" "TRIM not supported or not applicable (likely HDD)"
    fi
}

# Tune I/O scheduler based on storage type
tune_io_scheduler() {
    local device="${1:-$(ls /sys/block 2>/dev/null | grep -E '^sd|^nvme' | head -1)}"
    local scheduler="${2:-mq-deadline}"
    
    log_optimization "INFO" "Tuning I/O scheduler for $device to $scheduler..."
    
    if [[ -f "/sys/block/${device}/queue/scheduler" ]]; then
        # Get current schedulers (preserve order)
        local current_schedulers
        current_schedulers=$(cat "/sys/block/${device}/queue/scheduler" 2>/dev/null || echo "none")
        
        # Check if scheduler is available
        if echo "$current_schedulers" | tr -d '():' | grep -q "^${scheduler} "; then
            if printf '%s\n' "${scheduler} > [mq-deadline] [bfq]" | sudo tee "/sys/block/${device}/queue/scheduler" >/dev/null 2>&1; then
                log_optimization "INFO" "Successfully set I/O scheduler to $scheduler"
            else
                log_optimization "WARN" "Cannot change I/O scheduler (requires root privileges)"
            fi
        else
            log_optimization "WARN" "Scheduler $scheduler not available, keeping current"
        fi
    else
        log_optimization "WARN" "Cannot access I/O scheduler (likely NVMe or unsupported device)"
    fi
    return 0
}

# Tune queue depth
tune_queue_depth() {
    local device="${1:-$(ls /sys/block 2>/dev/null | grep -E '^sd|^nvme' | head -1)}"
    local depth="${2:-1024}"
    
    log_optimization "INFO" "Tuning queue depth for $device to $depth..."
    
    if [[ -f "/sys/block/${device}/queue/nr_requests" ]]; then
        if printf '%s\n' "$depth" | sudo tee "/sys/block/${device}/queue/nr_requests" >/dev/null 2>&1; then
            log_optimization "INFO" "Successfully set queue depth to $depth"
        else
            log_optimization "WARN" "Cannot tune queue depth (requires root privileges)"
        fi
        return 0
    else
        log_optimization "WARN" "Cannot tune queue depth (likely NVMe)"
        return 0
    fi
}

# Tune read ahead
tune_read_ahead() {
    local device="${1:-$(ls /sys/block 2>/dev/null | grep -E '^sd|^nvme' | head -1)}"
    local ahead="${2:-256}"
    
    log_optimization "INFO" "Tuning read ahead for $device to ${ahead}KB..."
    
    if [[ -f "/sys/block/${device}/queue/read_ahead_kb" ]]; then
        if printf '%s\n' "$ahead" | sudo tee "/sys/block/${device}/queue/read_ahead_kb" >/dev/null 2>&1; then
            log_optimization "INFO" "Successfully set read ahead to ${ahead}KB"
        else
            log_optimization "WARN" "Cannot tune read ahead (requires root privileges)"
        fi
        return 0
    else
        log_optimization "WARN" "Cannot tune read ahead (likely NVMe)"
        return 0
    fi
}

# Optimize filesystem based on storage type
optimize_filesystem() {
    local device="${1:-$(ls /sys/block 2>/dev/null | grep -E '^sd|^nvme' | head -1)}"
    local storage_type
    storage_type=$(detect_storage_type "$device")
    
    log_optimization "INFO" "Optimizing filesystem for $storage_type storage"
    
    case "$storage_type" in
        nvme)
            log_optimization "INFO" "Applying NVMe-specific optimizations..."
            
            # NVMe uses 'none' scheduler by default
            tune_io_scheduler "$device" "none"
            
            # Enable discard if supported
            enable_trim_support
            
            # Tune queue depth for NVMe
            tune_queue_depth "$device" 1024
            
            # Lower read ahead for sequential workloads
            tune_read_ahead "$device" 256
            
            log_optimization "INFO" "NVMe optimizations complete"
            ;;
            
        ssd_sata)
            log_optimization "INFO" "Applying SATA SSD optimizations..."
            
            # Enable noatime for SSDs
            enable_noatime
            
            # Use mq-deadline for SATA SSDs
            tune_io_scheduler "$device" "mq-deadline"
            
            # Enable discard for SSDs
            enable_trim_support
            
            # Moderate queue depth
            tune_queue_depth "$device" 512
            
            # Moderate read ahead
            tune_read_ahead "$device" 256
            
            log_optimization "INFO" "SATA SSD optimizations complete"
            ;;
            
        hdd)
            log_optimization "INFO" "Applying HDD optimizations..."
            
            # Enable noatime for HDDs (reduces unnecessary writes)
            enable_noatime
            
            # Use BFQ for HDDs (fairness and latency)
            tune_io_scheduler "$device" "bfq"
            
            # Higher read ahead for HDDs (they are slow)
            tune_read_ahead "$device" 1024
            
            # Don't enable discard on HDDs (no benefit)
            log_optimization "INFO" "Skipping TRIM for HDD (no benefit)"
            
            log_optimization "INFO" "HDD optimizations complete"
            ;;
            
        *)
            log_optimization "WARN" "Unknown storage type: $storage_type, using default optimizations"
            enable_noatime
            ;;
    esac
}

# Optimize mount options
optimize_mount_options() {
    log_optimization "INFO" "Optimizing mount options..."
    
    # Enable noatime
    enable_noatime
    
    # Enable discard (only for SSDs)
    enable_trim_support
    
    log_optimization "INFO" "Mount option optimization complete"
}

# Defragment filesystem (only for HDDs)
defragment_filesystem() {
    local device="${1:-$(ls /sys/block 2>/dev/null | grep -E '^sd|^nvme' | head -1)}"
    local storage_type
    storage_type=$(detect_storage_type "$device")
    
    log_optimization "INFO" "Checking defragmentation needs..."
    
    # Only defragment HDDs (SSDs don't benefit from defragmentation)
    if [[ "$storage_type" == "hdd" ]]; then
        log_optimization "INFO" "Detected HDD, checking for defragmentation..."
        
        # Check if e4defrag is available
        if command -v e4defrag &>/dev/null; then
            log_optimization "INFO" "Running e4defrag on root filesystem..."
            e4defrag / 2>/dev/null && {
                log_optimization "INFO" "Defragmentation complete"
                return 0
            }
        else
            log_optimization "WARN" "e4defrag not available, skipping defragmentation"
        fi
    else
        log_optimization "INFO" "Storage type is not HDD, skipping defragmentation"
    fi
}

# Clean filesystem cache
clean_filesystem_cache() {
    log_optimization "INFO" "Cleaning filesystem cache..."
    
    # Clear page cache, dentry cache, and inode cache
    sync
    echo 3 > /proc/sys/vm/drop_caches 2>/dev/null || {
        log_optimization "WARN" "Cannot clear cache (may require root)"
    }
    
    log_optimization "INFO" "Filesystem cache cleared"
}

# Main filesystem optimization
run_filesystem_optimization() {
    log_optimization "INFO" "Starting filesystem optimization..."
    
    # Detect all storage devices and optimize each
    for device in $(ls /sys/block 2>/dev/null | grep -E '^sd|^nvme' | sort); do
        log_optimization "INFO" "Optimizing device: $device"
        optimize_filesystem "$device"
    done
    
    # Optimize mount options
    optimize_mount_options
    
    # Clean cache
    clean_filesystem_cache
    
    log_optimization "INFO" "Filesystem optimization complete"
}

# Show filesystem optimization status
show_filesystem_optimization_status() {
    # Source optimize_functions.sh for get_optimization_status
    local SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    source "${SCRIPT_DIR}/optimize_functions.sh"
    
    log_optimization "INFO" "Filesystem optimization status:"
    echo ""
    echo "noatime: $(get_optimization_status noatime)"
    echo "discard: $(get_optimization_status discard)"
    echo ""
    
    # Show mount options
    echo "Current mount options:"
    mount | grep "^/dev.* on / " | awk '{print $3}' | tr ' ' '\n' | grep -E 'noatime|nodiratime|relatime|discard' || echo "  (none detected)"
    echo ""
}
