# Hardware-Aware Optimization Enhancement

## Overview

The current optimization plan provides generic filesystem and kernel tuning. This document adds **hardware-aware detection** to make optimizations more effective by adapting to the specific storage hardware being used.

## Hardware Detection Capabilities

### 1. Storage Type Detection

| Detection | Tool/Method | Use Case |
|-----------|-------------|----------|
| SSD vs HDD | `hdparm -I`, `smartctl`, `/sys/block/*/queue/rotational` | Apply different optimization strategies |
| NVMe vs SATA SSD | `lsblk -o model`, `nvme list`, `/sys/block/*/device/model` | Tune I/O scheduler and queue depth |
| RAID vs Single Disk | `/proc/mdstat`, `lsscsi` | Avoid optimizations that don't apply |

### 2. I/O Scheduler Detection

| Detection | Tool/Method | Use Case |
|-----------|-------------|----------|
| Current scheduler | `cat /sys/block/sda/queue/scheduler` | Apply appropriate scheduler |
| Multi-queue support | `cat /sys/block/sda/queue/nr_requests` | Enable MQ schedulers |

### 3. Queue Depth Analysis

| Detection | Tool/Method | Use Case |
|-----------|-------------|----------|
| Max queue depth | `cat /sys/block/*/queue/nr_requests` | Tune I/O depth for NVMe |
| Read ahead | `cat /sys/block/*/queue/read_ahead_kb` | Adjust for workload type |

### 4. TRIM/Discard Support

| Detection | Tool/Method | Use Case |
|-----------|-------------|----------|
| TRIM support | `fstrim --verify` | Enable discard only if supported |
| Firmware TRIM | `smartctl -a /dev/sdX` | Check for firmware-level TRIM |

## Hardware-Aware Optimization Strategies

### SSD Optimizations (All SSDs)

```bash
# I/O Scheduler
# NVMe: none (default)
# SATA SSD: mq-deadline or kyber
# HDD: bfq or deadline

# Mount Options
noatime,nodiratime,discard (if TRIM supported)

# Journal
journal_data=ordered (for ext4)

# Memory
vm.swappiness=10 (reduce swap usage)
vm.vfs_cache_pressure=100 (aggressive cache recycling)
```

### NVMe-Specific Optimizations

```bash
# I/O Scheduler
none (NVMe has built-in scheduler)

# Queue Depth
nr_requests=1024 (or higher for high-end NVMe)

# Read Ahead
read_ahead_kb=256 (lower for sequential workloads)

# Write Back Cache
vm.dirty_ratio=40
vm.dirty_background_ratio=10
```

### HDD Optimizations

```bash
# I/O Scheduler
bfq (fairness) or deadline (latency)

# Mount Options
noatime,nodiratime (avoid unnecessary writes)

# Journal
journal_data=ordered

# Read Ahead
read_ahead_kb=1024 (higher for random access)
```

## Implementation Plan

### New File: `optimize/optimize_hardware_detect.sh`

```bash
#!/bin/bash
# optimize/optimize_hardware_detect.sh
# Hardware detection and adaptive optimization

set -euo pipefail

source "$(dirname "$0")/optimize_functions.sh"

# Storage detection
detect_storage_type() {
    local device="$1"
    
    # Check if rotational (HDD) or non-rotational (SSD)
    local rotational=$(cat "/sys/block/${device}/queue/rotational" 2>/dev/null || echo "0")
    
    if [[ "$rotational" == "1" ]]; then
        echo "hdd"
    else
        # Check if NVMe
        if [[ -d "/sys/block/${device}/device/nvme_core" ]]; then
            echo "nvme"
        else
            echo "ssd_sata"
        fi
    fi
}

# I/O scheduler detection
detect_io_scheduler() {
    local device="$1"
    
    if [[ -f "/sys/block/${device}/queue/scheduler" ]]; then
        cat "/sys/block/${device}/queue/scheduler" | head -1 | tr -d '():'
    else
        echo "unknown"
    fi
}

# TRIM support detection
detect_trim_support() {
    # Check if filesystem supports discard
    if mount | grep -q "discard"; then
        echo "enabled"
    elif fstrim --verify 2>/dev/null; then
        echo "supported"
    else
        echo "unsupported"
    fi
}

# Queue depth detection
detect_queue_depth() {
    local device="$1"
    
    if [[ -f "/sys/block/${device}/queue/nr_requests" ]]; then
        cat "/sys/block/${device}/queue/nr_requests"
    else
        echo "unknown"
    fi
}

# Adaptive optimization based on hardware
adaptive_filesystem_optimize() {
    local device="${1:-$(ls /sys/block | grep -E 'sd|nvme' | head -1)}"
    local storage_type=$(detect_storage_type "$device")
    
    log_optimization "INFO" "Detected storage type: $storage_type"
    
    case "$storage_type" in
        nvme)
            log_optimization "INFO" "Applying NVMe-specific optimizations..."
            
            # No atime optimization (NVMe already fast)
            # Enable discard if supported
            enable_trim_support
            
            # Tune queue depth
            tune_queue_depth 1024
            
            ;;
        ssd_sata)
            log_optimization "INFO" "Applying SATA SSD optimizations..."
            
            # Enable noatime
            enable_noatime
            
            # Enable discard
            enable_trim_support
            
            # Use mq-deadline scheduler
            tune_io_scheduler "mq-deadline"
            
            ;;
        hdd)
            log_optimization "INFO" "Applying HDD optimizations..."
            
            # Enable noatime
            enable_noatime
            
            # Use BFQ scheduler
            tune_io_scheduler "bfq"
            
            # Higher read ahead
            tune_read_ahead 1024
            
            ;;
    esac
}

# Adaptive kernel optimization
adaptive_kernel_optimize() {
    local storage_type=$(detect_storage_type "$(ls /sys/block | grep -E 'sd|nvme' | head -1)")
    
    log_optimization "INFO" "Adapting kernel settings for: $storage_type"
    
    case "$storage_type" in
        nvme)
            # NVMe prefers lower latency
            sysctl -w vm.swappiness=5 2>/dev/null || true
            sysctl -w net.core.netdev_max_backlog=5000 2>/dev/null || true
            
            ;;
        ssd_sata)
            # Balanced approach
            sysctl -w vm.swappiness=10 2>/dev/null || true
            
            ;;
        hdd)
            # HDD needs more buffer
            sysctl -w vm.swappiness=20 2>/dev/null || true
            sysctl -w vm.vfs_cache_pressure=50 2>/dev/null || true
            ;;
    esac
}
```

## Benefits of Hardware-Aware Optimizations

1. **Better Performance**: Optimizations tailored to the actual hardware
2. **Safety**: Avoid applying inappropriate settings (e.g., discard on HDDs)
3. **Transparency**: Users see what was detected and optimized
4. **Flexibility**: Can be combined with manual overrides

## Implementation Priority

- [ ] Create `optimize_hardware_detect.sh`
- [ ] Update `optimize_filesystem.sh` to call detection functions
- [ ] Update `optimize_kernel.sh` to call detection functions
- [ ] Add CLI command: `asl optimize detect`
- [ ] Update documentation
- [ ] Add user preferences for hardware detection
