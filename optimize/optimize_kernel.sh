#!/bin/bash
# optimize/optimize_kernel.sh
# Hardware-aware kernel optimization functions for ASL
# Adapts kernel tuning based on detected storage hardware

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

# Apply NVMe-specific kernel parameters
apply_nvme_kernel_params() {
    log_optimization "INFO" "Applying NVMe-specific kernel parameters..."
    
    # Lower swappiness for NVMe (fast storage, less need for swap)
    sysctl -w vm.swappiness=5 2>/dev/null || log_optimization "WARN" "Cannot set vm.swappiness"
    
    # Increase network backlog for NVMe networks
    sysctl -w net.core.netdev_max_backlog=5000 2>/dev/null || log_optimization "WARN" "Cannot set netdev_max_backlog"
    
    # Aggressive cache recycling for NVMe (fast storage)
    sysctl -w vm.vfs_cache_pressure=100 2>/dev/null || log_optimization "WARN" "Cannot set vfs_cache_pressure"
    
    # Lower dirty ratio for NVMe (faster writes)
    sysctl -w vm.dirty_ratio=40 2>/dev/null || log_optimization "WARN" "Cannot set dirty_ratio"
    
    # Lower dirty background ratio for NVMe
    sysctl -w vm.dirty_background_ratio=10 2>/dev/null || log_optimization "WARN" "Cannot set dirty_background_ratio"
    
    # Increase file max
    sysctl -w fs.file-max=2097152 2>/dev/null || log_optimization "WARN" "Cannot set fs.file-max"
    
    # Increase TCP backlog for NVMe networking
    sysctl -w net.ipv4.tcp_max_syn_backlog=8192 2>/dev/null || log_optimization "WARN" "Cannot set tcp_max_syn_backlog"
    
    log_optimization "INFO" "NVMe kernel parameters applied"
}

# Apply SATA SSD-specific kernel parameters
apply_sata_kernel_params() {
    log_optimization "INFO" "Applying SATA SSD-specific kernel parameters..."
    
    # Moderate swappiness for SATA SSDs
    sysctl -w vm.swappiness=10 2>/dev/null || log_optimization "WARN" "Cannot set vm.swappiness"
    
    # Moderate cache pressure
    sysctl -w vm.vfs_cache_pressure=100 2>/dev/null || log_optimization "WARN" "Cannot set vfs_cache_pressure"
    
    # Balanced dirty ratios
    sysctl -w vm.dirty_ratio=30 2>/dev/null || log_optimization "WARN" "Cannot set dirty_ratio"
    sysctl -w vm.dirty_background_ratio=10 2>/dev/null || log_optimization "WARN" "Cannot set dirty_background_ratio"
    
    # Increase file max
    sysctl -w fs.file-max=2097152 2>/dev/null || log_optimization "WARN" "Cannot set fs.file-max"
    
    log_optimization "INFO" "SATA SSD kernel parameters applied"
}

# Apply HDD-specific kernel parameters
apply_hdd_kernel_params() {
    log_optimization "INFO" "Applying HDD-specific kernel parameters..."
    
    # Higher swappiness for HDDs (slower storage, more swap usage)
    sysctl -w vm.swappiness=20 2>/dev/null || log_optimization "WARN" "Cannot set vm.swappiness"
    
    # Lower cache pressure to keep data in cache longer
    sysctl -w vm.vfs_cache_pressure=50 2>/dev/null || log_optimization "WARN" "Cannot set vfs_cache_pressure"
    
    # Higher dirty ratios for HDDs (slower writes)
    sysctl -w vm.dirty_ratio=60 2>/dev/null || log_optimization "WARN" "Cannot set dirty_ratio"
    sysctl -w vm.dirty_background_ratio=20 2>/dev/null || log_optimization "WARN" "Cannot set dirty_background_ratio"
    
    # Increase file max
    sysctl -w fs.file-max=2097152 2>/dev/null || log_optimization "WARN" "Cannot set fs.file-max"
    
    # Increase TCP backlog for HDD networking
    sysctl -w net.ipv4.tcp_max_syn_backlog=4096 2>/dev/null || log_optimization "WARN" "Cannot set tcp_max_syn_backlog"
    
    log_optimization "INFO" "HDD kernel parameters applied"
}

# Apply default kernel parameters (balanced)
apply_default_kernel_params() {
    log_optimization "INFO" "Applying default kernel parameters..."
    
    # Default swappiness
    sysctl -w vm.swappiness=10 2>/dev/null || log_optimization "WARN" "Cannot set vm.swappiness"
    
    # Default cache pressure
    sysctl -w vm.vfs_cache_pressure=100 2>/dev/null || log_optimization "WARN" "Cannot set vfs_cache_pressure"
    
    # Default dirty ratios
    sysctl -w vm.dirty_ratio=20 2>/dev/null || log_optimization "WARN" "Cannot set dirty_ratio"
    sysctl -w vm.dirty_background_ratio=10 2>/dev/null || log_optimization "WARN" "Cannot set dirty_background_ratio"
    
    # Increase file max
    sysctl -w fs.file-max=2097152 2>/dev/null || log_optimization "WARN" "Cannot set fs.file-max"
    
    log_optimization "INFO" "Default kernel parameters applied"
}

# Apply network optimizations
apply_network_optimizations() {
    log_optimization "INFO" "Applying network optimizations..."
    
    # Increase TCP window size
    sysctl -w net.ipv4.tcp_window_scaling=1 2>/dev/null || true
    sysctl -w net.ipv4.tcp_sack=1 2>/dev/null || true
    
    # Reduce TCP keepalive time
    sysctl -w net.ipv4.tcp_keepalive_time=600 2>/dev/null || true
    sysctl -w net.ipv4.tcp_keepalive_intvl=60 2>/dev/null || true
    sysctl -w net.ipv4.tcp_keepalive_probes=5 2>/dev/null || true
    
    # Increase TCP backlog
    sysctl -w net.ipv4.tcp_max_syn_backlog=8192 2>/dev/null || true
    sysctl -w net.core.somaxconn=65535 2>/dev/null || true
    
    # Enable BBR congestion control
    sysctl -w net.ipv4.tcp_congestion_control=bbr 2>/dev/null || true
    
    log_optimization "INFO" "Network optimizations applied"
}

# Apply memory optimizations
apply_memory_optimizations() {
    log_optimization "INFO" "Applying memory optimizations..."
    
    # Lower swappiness (less swap usage)
    sysctl -w vm.swappiness=10 2>/dev/null || log_optimization "WARN" "Cannot set vm.swappiness"
    
    # Aggressive cache recycling
    sysctl -w vm.vfs_cache_pressure=100 2>/dev/null || log_optimization "WARN" "Cannot set vfs_cache_pressure"
    
    # Lower dirty ratios (faster writeback)
    sysctl -w vm.dirty_ratio=20 2>/dev/null || log_optimization "WARN" "Cannot set dirty_ratio"
    sysctl -w vm.dirty_background_ratio=10 2>/dev/null || log_optimization "WARN" "Cannot set dirty_background_ratio"
    
    # Increase file max
    sysctl -w fs.file-max=2097152 2>/dev/null || log_optimization "WARN" "Cannot set fs.file-max"
    
    log_optimization "INFO" "Memory optimizations applied"
}

# Apply CPU optimizations
apply_cpu_optimizations() {
    log_optimization "INFO" "Applying CPU optimizations..."
    
    # Increase scheduler tick rate
    sysctl -w kernel.sched_min_granularity_ns=5000000 2>/dev/null || true
    sysctl -w kernel.sched_migration_cost_ns=500000 2>/dev/null || true
    
    # Enable CPU frequency scaling
    sysctl -w kernel.threads_max=256 2>/dev/null || true
    
    log_optimization "INFO" "CPU optimizations applied"
}

# Detect and apply appropriate kernel parameters
apply_kernel_parameters() {
    local device="${1:-$(ls /sys/block 2>/dev/null | grep -E '^sd|^nvme' | head -1)}"
    local storage_type
    storage_type=$(detect_storage_type "$device")
    
    log_optimization "INFO" "Applying kernel parameters for $storage_type storage"
    
    case "$storage_type" in
        nvme)
            apply_nvme_kernel_params
            ;;
        ssd_sata)
            apply_sata_kernel_params
            ;;
        hdd)
            apply_hdd_kernel_params
            ;;
        *)
            apply_default_kernel_params
            ;;
    esac
}

# Main kernel optimization
run_kernel_optimization() {
    log_optimization "INFO" "Starting kernel optimization..."
    
    # Detect storage type and apply appropriate kernel parameters
    local device
    device=$(ls /sys/block 2>/dev/null | grep -E '^sd|^nvme' | head -1)
    
    if [[ -n "$device" ]]; then
        apply_kernel_parameters "$device"
    else
        log_optimization "WARN" "No storage device found, applying default parameters"
        apply_default_kernel_params
    fi
    
    # Apply network optimizations
    apply_network_optimizations
    
    # Apply memory optimizations
    apply_memory_optimizations
    
    # Apply CPU optimizations
    apply_cpu_optimizations
    
    log_optimization "INFO" "Kernel optimization complete"
}

# Show current kernel parameters
show_kernel_parameters() {
    log_optimization "INFO" "Current kernel parameters:"
    echo ""
    echo "vm.swappiness: $(sysctl vm.swappiness 2>/dev/null | awk '{print $3}')"
    echo "vm.vfs_cache_pressure: $(sysctl vm.vfs_cache_pressure 2>/dev/null | awk '{print $3}')"
    echo "vm.dirty_ratio: $(sysctl vm.dirty_ratio 2>/dev/null | awk '{print $3}')"
    echo "vm.dirty_background_ratio: $(sysctl vm.dirty_background_ratio 2>/dev/null | awk '{print $3}')"
    echo "fs.file-max: $(sysctl fs.file-max 2>/dev/null | awk '{print $3}')"
    echo "net.ipv4.tcp_max_syn_backlog: $(sysctl net.ipv4.tcp_max_syn_backlog 2>/dev/null | awk '{print $3}')"
    echo "net.core.somaxconn: $(sysctl net.core.somaxconn 2>/dev/null | awk '{print $3}')"
    echo "net.ipv4.tcp_congestion_control: $(sysctl net.ipv4.tcp_congestion_control 2>/dev/null | awk '{print $3}')"
}

# Show kernel optimization status
show_kernel_optimization_status() {
    # Source optimize_functions.sh for log_optimization
    local SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    source "${SCRIPT_DIR}/optimize_functions.sh"
    
    log_optimization "INFO" "Kernel optimization status:"
    echo ""
    echo "Current kernel parameters:"
    show_kernel_parameters
    echo ""
}
