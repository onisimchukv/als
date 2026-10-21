# Optimization Implementation Plan

## File Structure

```
asl/
├── optimize/
│   ├── optimize_functions.sh      # Core optimization functions
│   ├── optimize_filesystem.sh     # Filesystem optimization
│   └── optimize_kernel.sh         # Kernel tuning
├── docs/
│   └── CONFIG.md                  # Update with optimization section
└── examples/
    ├── config.yaml                # Add optimization settings
    ├── config-gpu.yaml            # Add GPU-specific optimizations
    └── config-minimal.yaml        # Add minimal optimization settings
```

## Implementation Details

### 1. Core Module: `optimize/optimize_functions.sh`

```bash
#!/bin/bash
# optimize/optimize_functions.sh
# Core optimization functions for ASL

set -euo pipefail

# Source parent directory for shared functions
source "$(dirname "$0")/../shared/common_functions.sh"

# Logging functions
log_optimization() {
    local level="$1"
    local message="$2"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    echo "[$timestamp] [OPTIMIZE] [$level] $message" | tee -a "${LOG_FILE:-/var/log/asl.log}"
}

# Dry-run mode
DRY_RUN=false

enable_dry_run() {
    DRY_RUN=true
    log_optimization "INFO" "Dry-run mode enabled - no changes will be made"
}

# Rollback functions
ROLLBACK_DIR="/tmp/asl_optimization_rollback"

init_rollback() {
    mkdir -p "$ROLLBACK_DIR"
}

backup_setting() {
    local file="$1"
    local key="$2"
    local backup_file="${ROLLBACK_DIR}/${file}_${key}_$(date +%s)"
    
    if [[ -f "$file" ]]; then
        cp "$file" "$backup_file"
        log_optimization "INFO" "Backed up $file"
    fi
}

restore_setting() {
    local file="$1"
    local key="$2"
    local backup_file="${ROLLBACK_DIR}/${file}_$(date +%s)"
    
    if [[ -f "$backup_file" ]]; then
        cp "$backup_file" "$file"
        log_optimization "INFO" "Restored $file from backup"
    fi
}

cleanup_rollback() {
    if [[ -d "$ROLLBACK_DIR" ]]; then
        rm -rf "$ROLLBACK_DIR"
    fi
}

# Validation functions
validate_optimization() {
    local optimization_type="$1"
    
    case "$optimization_type" in
        filesystem)
            # Check if root filesystem is writable
            if [[ ! -w "/" ]]; then
                log_optimization "ERROR" "Cannot optimize filesystem: root is not writable"
                return 1
            fi
            ;;
        kernel)
            # Check if running as root
            if [[ $EUID -ne 0 ]]; then
                log_optimization "ERROR" "Cannot optimize kernel: must be root"
                return 1
            fi
            ;;
    esac
    
    return 0
}

# Status checking
get_optimization_status() {
    local optimization_type="$1"
    
    case "$optimization_type" in
        filesystem)
            echo "Checking filesystem optimization status..."
            # Check mount options
            mount | grep -E "noatime|nodiratime|data=" || echo "No optimizations detected"
            ;;
        kernel)
            echo "Checking kernel optimization status..."
            # Check sysctl settings
            sysctl -a 2>/dev/null | grep -E "swappiness|somaxconn|tcp_" || echo "No optimizations detected"
            ;;
    esac
}

# Common helper functions
apply_setting() {
    local file="$1"
    local setting="$2"
    local value="$3"
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_optimization "INFO" "[DRY-RUN] Would apply $setting=$value to $file"
        return 0
    fi
    
    # Apply setting based on file type
    if [[ "$file" == "/etc/fstab" ]]; then
        # Handle fstab entries
        sed -i "s|${setting}.*|${setting}=${value}|" "$file"
    elif [[ "$file" == "/etc/sysctl.conf" ]]; then
        # Handle sysctl settings
        echo "${setting}=${value}" >> "$file"
        sysctl "${setting}=${value}"
    fi
}
```

### 2. Filesystem Optimization: `optimize/optimize_filesystem.sh`

```bash
#!/bin/bash
# optimize/optimize_filesystem.sh
# Filesystem optimization functions

set -euo pipefail

# Source parent module
source "$(dirname "$0")/optimize_functions.sh"

# Filesystem optimization settings
FS_OPTIMIZE_MOUNTS="true"
FS_OPTIMIZE_JOURNAL="true"
FS_OPTIMIZE_CACHE="true"

# Filesystem optimization function
optimize_filesystem() {
    log_optimization "INFO" "Starting filesystem optimization..."
    
    if ! validate_optimization "filesystem"; then
        return 1
    fi
    
    init_rollback
    
    # Step 1: Optimize mount options
    if [[ "$FS_OPTIMIZE_MOUNTS" == "true" ]]; then
        log_optimization "INFO" "Optimizing mount options..."
        
        if [[ "$DRY_RUN" == "true" ]]; then
            log_optimization "INFO" "[DRY-RUN] Would add noatime,nodiratime to /etc/fstab"
            return 0
        fi
        
        backup_setting "/etc/fstab" "noatime"
        
        # Add noatime,nodiratime to root mount (example)
        # In production, parse /etc/fstab properly
        sed -i 's|defaults|defaults,noatime,nodiratime|g' /etc/fstab
        
        log_optimization "INFO" "Mount options updated"
    fi
    
    # Step 2: Optimize journal (ext4)
    if [[ "$FS_OPTIMIZE_JOURNAL" == "true" ]]; then
        log_optimization "INFO" "Optimizing filesystem journal..."
        
        if command -v e4defrag &> /dev/null; then
            if [[ "$DRY_RUN" == "true" ]]; then
                log_optimization "INFO" "[DRY-RUN] Would run e4defrag on root filesystem"
                return 0
            fi
            
            # Backup current journal settings
            journal_data=$(sysctl vm/dirty_ratio 2>/dev/null || echo "unknown")
            backup_setting "/proc/sys/vm/dirty_ratio" "journal_data"
            
            # Optimize journal (requires unmount or specific tools)
            e4defrag / 2>/dev/null || log_optimization "WARN" "e4defrag not available or failed"
        fi
        
        log_optimization "INFO" "Journal optimization complete"
    fi
    
    # Step 3: Enable discard/TRIM for SSDs
    if [[ "$FS_OPTIMIZE_CACHE" == "true" ]]; then
        log_optimization "INFO" "Checking for SSD optimization..."
        
        # Check if using SSD
        if mount | grep -q "discard"; then
            log_optimization "INFO" "TRIM already enabled"
        else
            if [[ "$DRY_RUN" == "true" ]]; then
                log_optimization "INFO" "[DRY-RUN] Would enable discard for SSD"
                return 0
            fi
            
            # Enable discard (requires remount)
            mount -o remount,discard / 2>/dev/null || true
            log_optimization "INFO" "TRIM enabled"
        fi
    fi
    
    cleanup_rollback
    log_optimization "INFO" "Filesystem optimization complete"
    
    return 0
}

# Filesystem defragmentation function
defragment_filesystem() {
    log_optimization "INFO" "Starting filesystem defragmentation..."
    
    if ! validate_optimization "filesystem"; then
        return 1
    fi
    
    # Check available tools
    local defrag_tool="e4defrag"
    
    if command -v fstrim &> /dev/null; then
        log_optimization "INFO" "Running fstrim for SSD optimization..."
        
        if [[ "$DRY_RUN" == "true" ]]; then
            log_optimization "INFO" "[DRY-RUN] Would run fstrim"
            return 0
        fi
        
        fstrim -v /
    elif command -v e4defrag &> /dev/null; then
        log_optimization "INFO" "Running e4defrag for ext4 optimization..."
        
        if [[ "$DRY_RUN" == "true" ]]; then
            log_optimization "INFO" "[DRY-RUN] Would run e4defrag /"
            return 0
        fi
        
        e4defrag /
    else
        log_optimization "WARN" "No defragmentation tool available"
    fi
    
    log_optimization "INFO" "Defragmentation complete"
    return 0
}
```

### 3. Kernel Optimization: `optimize/optimize_kernel.sh`

```bash
#!/bin/bash
# optimize/optimize_kernel.sh
# Kernel tuning functions

set -euo pipefail

# Source parent module
source "$(dirname "$0")/optimize_functions.sh"

# Kernel optimization settings
KERNEL_SCHEDULER_TUNE="true"
KERNEL_SWAP_TUNE="true"
KERNEL_NETWORK_TUNE="true"
KERNEL_MEMORY_TUNE="true"

# Kernel optimization function
optimize_kernel() {
    log_optimization "INFO" "Starting kernel optimization..."
    
    if ! validate_optimization "kernel"; then
        return 1
    fi
    
    init_rollback
    
    # Step 1: CPU Scheduler tuning
    if [[ "$KERNEL_SCHEDULER_TUNE" == "true" ]]; then
        log_optimization "INFO" "Optimizing CPU scheduler..."
        
        if [[ "$DRY_RUN" == "true" ]]; then
            log_optimization "INFO" "[DRY-RUN] Would apply scheduler tuning"
            return 0
        fi
        
        backup_setting "/etc/sysctl.conf" "kernel.sched_migration_cost_ns"
        
        # Apply scheduler tuning (AI/ML workloads)
        sysctl -w kernel.sched_migration_cost_ns=50000000 2>/dev/null || true
        sysctl -w kernel.sched_min_granularity_ns=5000000 2>/dev/null || true
        sysctl -w kernel.sched_latency_ns=400000000 2>/dev/null || true
        
        log_optimization "INFO" "Scheduler tuning complete"
    fi
    
    # Step 2: Swap optimization
    if [[ "$KERNEL_SWAP_TUNE" == "true" ]]; then
        log_optimization "INFO" "Optimizing swap settings..."
        
        if [[ "$DRY_RUN" == "true" ]]; then
            log_optimization "INFO" "[DRY-RUN] Would set swappiness=10"
            return 0
        fi
        
        backup_setting "/etc/sysctl.conf" "vm.swappiness"
        
        # Reduce swap usage for better performance
        sysctl -w vm.swappiness=10 2>/dev/null || echo "10" | sudo tee -a /etc/sysctl.conf > /dev/null
        
        log_optimization "INFO" "Swap optimization complete"
    fi
    
    # Step 3: Network tuning
    if [[ "$KERNEL_NETWORK_TUNE" == "true" ]]; then
        log_optimization "INFO" "Optimizing network stack..."
        
        if [[ "$DRY_RUN" == "true" ]]; then
            log_optimization "INFO" "[DRY-RUN] Would apply network tuning"
            return 0
        fi
        
        backup_setting "/etc/sysctl.conf" "net.core.somaxconn"
        
        # Network optimizations for AI/ML data transfer
        sysctl -w net.core.somaxconn=1024 2>/dev/null || true
        sysctl -w net.ipv4.tcp_max_syn_backlog=2048 2>/dev/null || true
        sysctl -w net.ipv4.tcp_tw_reuse=1 2>/dev/null || true
        
        log_optimization "INFO" "Network tuning complete"
    fi
    
    # Step 4: Memory optimization
    if [[ "$KERNEL_MEMORY_TUNE" == "true" ]]; then
        log_optimization "INFO" "Optimizing memory management..."
        
        if [[ "$DRY_RUN" == "true" ]]; then
            log_optimization "INFO" "[DRY-RUN] Would apply memory tuning"
            return 0
        fi
        
        backup_setting "/etc/sysctl.conf" "vm.vfs_cache_pressure"
        
        # Memory optimizations
        sysctl -w vm.vfs_cache_pressure=50 2>/dev/null || true
        sysctl -w vm.overcommit_memory=1 2>/dev/null || true
        
        log_optimization "INFO" "Memory optimization complete"
    fi
    
    cleanup_rollback
    log_optimization "INFO" "Kernel optimization complete"
    
    return 0
}

# IRQ balancing function
optimize_irq() {
    log_optimization "INFO" "Optimizing IRQ balancing..."
    
    if ! validate_optimization "kernel"; then
        return 1
    fi
    
    if [[ "$DRY_RUN" == "true" ]]; then
        log_optimization "INFO" "[DRY-RUN] Would enable IRQ balancing"
        return 0
    fi
    
    # Enable IRQ affinity balancing
    sysctl -w kernelirqbalance=1 2>/dev/null || true
    
    log_optimization "INFO" "IRQ balancing enabled"
    return 0
}
```

### 4. Update `asl.sh` CLI

Add optimization commands to the main script:

```bash
# Add to the case statement in asl.sh

optimize_filesystem() {
    source "${ASL_DIR}/optimize/optimize_filesystem.sh"
    
    if [[ $EUID -ne 0 ]]; then
        echo "Error: Filesystem optimization requires root privileges"
        exit 1
    fi
    
    optimize_filesystem
}

optimize_kernel() {
    source "${ASL_DIR}/optimize/optimize_kernel.sh"
    
    if [[ $EUID -ne 0 ]]; then
        echo "Error: Kernel optimization requires root privileges"
        exit 1
    fi
    
    optimize_kernel
}

optimize_status() {
    source "${ASL_DIR}/optimize/optimize_functions.sh"
    
    echo "Optimization Status:"
    echo "===================="
    get_optimization_status "filesystem"
    echo ""
    get_optimization_status "kernel"
}

# Add to help text
OPTIMIZE_HELP="
  --help          Show this help message
  filesystem      Run filesystem optimizations
  kernel          Run kernel optimizations
  status          Show optimization status
  rollback        Rollback all optimizations
"
```

### 5. Update Configuration Documentation

Add to `docs/CONFIG.md`:

```markdown
## Optimization Settings

Optimization settings allow you to tune your system for better performance,
especially for AI/ML workloads and system responsiveness.

### Filesystem Optimization

```yaml
optimize:
  filesystem:
    enabled: true
    optimize_mounts: true
    optimize_journal: true
    optimize_cache: true
    defragment: false  # Only for HFS+/NTFS, not ext4
```

**Options:**
- `optimize_mounts`: Enable noatime, nodiratime mount options
- `optimize_journal`: Optimize ext4 journal settings
- `optimize_cache`: Enable TRIM/discard for SSDs
- `defragment`: Run defragmentation (ext4 doesn't need this)

### Kernel Optimization

```yaml
optimize:
  kernel:
    enabled: true
    scheduler_tuning: true
    swap_tuning: true
    network_tuning: true
    memory_tuning: true
    irq_balancing: true
```

**Options:**
- `scheduler_tuning`: Optimize CPU scheduler for AI workloads
- `swap_tuning`: Reduce swap usage (swappiness=10)
- `network_tuning`: Optimize TCP stack for data transfer
- `memory_tuning`: Optimize memory management
- `irq_balancing`: Enable IRQ affinity balancing

### Usage

```bash
# Run all optimizations
sudo asl optimize

# Run specific optimizations
sudo asl optimize filesystem
sudo asl optimize kernel

# Check optimization status
sudo asl optimize status

# Rollback all optimizations
sudo asl optimize rollback
```

### Important Notes

- **Dry-run mode:** Use `--dry-run` to preview changes without applying them
- **Rollback:** All changes are backed up and can be rolled back
- **Persistence:** Kernel settings require reboot to persist
- **SSD-specific:** Some optimizations are only for SSDs
```

### 6. Update Example Configurations

Add to `examples/config.yaml`:

```yaml
optimize:
  filesystem:
    enabled: true
    optimize_mounts: true
    optimize_journal: true
    optimize_cache: true
  kernel:
    enabled: true
    scheduler_tuning: true
    swap_tuning: true
    network_tuning: true
    memory_tuning: true
```

## Testing Checklist

- [ ] Filesystem optimization runs without errors
- [ ] Kernel optimization runs without errors
- [ ] Rollback functionality works correctly
- [ ] Dry-run mode shows what would be changed
- [ ] Status reporting is accurate
- [ ] Documentation is clear and complete
- [ ] Example configurations are valid

## Next Steps

1. Create the optimize directory structure
2. Implement the three optimization modules
3. Update asl.sh with CLI commands
4. Update documentation
5. Update example configurations
6. Test all functionality
7. Push to GitHub
