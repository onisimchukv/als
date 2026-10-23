# Configuration Guide

Configuration options and settings for ASL (Agentic Linux Setup).

## Configuration File

ASL uses a configuration file located at `~/.asl/config.yaml` (or `~/.asl/config` for older versions).

### Configuration Format

```yaml
# ASL Configuration File
# Location: ~/.asl/config.yaml

# General Settings
general:
  name: "My Agent System"
  version: "1.0.0"
  log_level: "INFO"  # DEBUG, INFO, WARNING, ERROR
  log_retention_days: 30

# Environment Settings
environment:
  python_version: "3.12"
  python_venv_name: "asl-env"
  python_packages:
    - "python-dotenv"
    - "requests"
    - "aiohttp"
    - "asyncio"

# Docker Settings
docker:
  enabled: true
  daemon_config:
    storage_driver: "overlay2"
    log_driver: "json-file"
  compose:
    enabled: true
    default_network: "asl-network"
    default_memory: "4g"
    default_cpu: "50%"
  containerd:
    enabled: false
  buildah:
    enabled: false
  skopeo:
    enabled: false

# GPU/CUDA Settings
gpu:
  enabled: false
  cuda_version: "12.8"
  pytorch_cuda_version: "cu128"
  tensorflow_cuda_version: "12.8"
  check_on_startup: true

# Secrets Management
secrets:
  enabled: true
  storage_backend: "file"  # file, vault, aws-secrets-manager
  encryption:
    enabled: true
    algorithm: "aes-256-gcm"
  rotation:
    enabled: false
    interval_days: 30
  default_secrets:
    api_key: ""
    database_url: ""
    redis_url: ""

# Services Configuration
services:
  llama-cpp:
    enabled: false
    port: 8080
    model_path: "/models"
    context_length: 4096
    batch_size: 512
    n_threads: 0  # Auto-detect
    n_gpu_layers: 0  # Auto-detect
    memory_f16: true
    flash_attn: false
    verbose: false
    restart_policy:
      enabled: true
      max_restarts: 0  # 0 = unlimited
      restart_delay: 60  # seconds

# Agent Frameworks
agents:
  frameworks:
    - "langchain"
    - "crewai"
    - "autogen"
  default_framework: "langchain"
  installation_path: "/opt/asl/agents"
  enable_auto_update: false
  update_check_interval_days: 7

# Cleanup Settings
cleanup:
  enabled: true
  auto_run: false
  schedule: "0 2 * * *"  # Cron format
  dry_run: false
  skip_directories:
    - "/home"
    - "/etc"
    - "/var/log"
  max_age_days: 7
  max_size_mb: 1024

# Backup Settings
backup:
  enabled: true
  schedule: "0 3 * * *"  # Cron format
  retention_days: 7
  compression: true
  compression_level: 6
  backup_path: "/backup/asl"
  notify_on_success: false
  notify_on_failure: true
  email: ""
  slack_webhook: ""

# Monitoring Settings
monitoring:
  enabled: false
  metrics_enabled: true
  metrics_port: 9090
  metrics_path: "/metrics"
  health_check_interval: 30
  alerts:
    email_enabled: false
    slack_enabled: false
    webhook_url: ""

# Hooks
hooks:
  enabled: true
  on_install: "/usr/local/bin/asl-install-hook"
  on_update: "/usr/local/bin/asl-update-hook"
  on_cleanup: "/usr/local/bin/asl-cleanup-hook"
  on_backup: "/usr/local/bin/asl-backup-hook"
  on_restore: "/usr/local/bin/asl-restore-hook"

# Custom Directories
custom:
  cache_dir: "/tmp/asl-cache"
  models_dir: "/home/user/models"
  data_dir: "/home/user/asl-data"
  logs_dir: "/home/user/asl-logs"
  backups_dir: "/home/user/asl-backups"
```

# Optimization Settings

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| OPTIMIZE_FILESYSTEM | boolean | false | Enable filesystem optimizations |
| OPTIMIZE_KERNEL | boolean | false | Enable kernel optimizations |

## Hardware-Aware Optimization Settings

ASL now includes hardware-aware optimization modules that automatically detect your storage hardware and apply appropriate settings.

### Hardware Detection Settings

These settings are automatically applied based on detected hardware:

| Detection Type | Description |
|---------------|-------------|
| Storage Type | NVMe, SATA SSD, or HDD detected via /sys/block/*/queue/rotational |
| I/O Scheduler | Applied based on storage type (none for NVMe, mq-deadline for SSD, bfq for HDD) |
| Queue Depth | Optimized for storage type |
| Read-Ahead | Configured based on workload and storage type |
| TRIM Support | Discard support detection and configuration |

### Manual Optimization Commands

```bash
# Detect storage hardware
./asl.sh --hardware detect

# Apply hardware-aware optimizations
./asl.sh --hardware optimize

# Show optimization status
./asl.sh --hardware status
```

### Manual Filesystem Optimization

```bash
# Apply filesystem optimizations for detected hardware
./asl.sh --filesystem optimize

# Show filesystem optimization status
./asl.sh --filesystem status
```

### Manual Kernel Optimization

```bash
# Apply kernel optimizations for detected hardware
./asl.sh --kernel optimize

# Show kernel optimization status
./asl.sh --kernel status
```

## Command-Line Configuration


You can also configure ASL using command-line options:

```bash
# Set log level
./asl.sh config --log-level DEBUG

# Set Python version
./asl.sh config --python-version 3.11

# Enable Docker
./asl.sh config --docker-enabled

# Set llama.cpp port
./asl.sh config --llama-cpp-port 8081

# View current configuration
./asl.sh config --show

# Reset configuration to defaults
./asl.sh config --reset
```

## Configuration Options Reference

### General Settings

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| name | string | "ASL" | System name |
| version | string | "1.0.0" | System version |
| log_level | string | "INFO" | Logging verbosity |
| log_retention_days | integer | 30 | Days to keep logs |

### Python Environment

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| python_version | string | "3.12" | Python version to install |
| python_venv_name | string | "asl-env" | Virtual environment name |
| python_packages | array | [] | Additional Python packages |

### Docker Settings

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| enabled | boolean | true | Enable Docker components |
| storage_driver | string | "overlay2" | Docker storage driver |
| log_driver | string | "json-file" | Docker logging driver |
| compose.enabled | boolean | true | Enable Docker Compose |
| containerd.enabled | boolean | false | Enable Containerd |
| buildah.enabled | boolean | false | Enable Buildah |
| skopeo.enabled | boolean | false | Enable Skopeo |

### GPU Settings

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| enabled | boolean | false | Enable GPU support |
| cuda_version | string | "12.8" | CUDA version to install |
| check_on_startup | boolean | true | Check GPU on startup |

### Secrets Settings

| Option | Type | Default | Description |
|--------|------|-------------|-------------|
| enabled | boolean | true | Enable secrets management |
| storage_backend | string | "file" | Storage backend type |
| encryption.enabled | boolean | true | Enable encryption |
| rotation.enabled | boolean | false | Enable secret rotation |
| rotation.interval_days | integer | 30 | Rotation interval |

### Services Settings

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| llama-cpp.enabled | boolean | false | Enable llama.cpp service |
| llama-cpp.port | integer | 8080 | Service port |
| llama-cpp.model_path | string | "/models" | Model storage path |
| llama-cpp.n_threads | integer | 0 | CPU threads (0 = auto) |
| llama-cpp.n_gpu_layers | integer | 0 | GPU layers (0 = auto) |
| restart_policy.enabled | boolean | true | Auto-restart on failure |

### Agents Settings

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| frameworks | array | ["langchain"] | Agent frameworks to install |
| default_framework | string | "langchain" | Default framework |
| enable_auto_update | boolean | false | Auto-update frameworks |
| update_check_interval_days | integer | 7 | Update check interval |

### Cleanup Settings

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| enabled | boolean | true | Enable cleanup |
| auto_run | boolean | false | Auto-run cleanup |
| schedule | string | "0 2 * * *" | Cron schedule |
| dry_run | boolean | false | Show what would be cleaned |
| skip_directories | array | [] | Directories to skip |
| max_age_days | integer | 7 | Max age of files to keep |
| max_size_mb | integer | 1024 | Max size in MB |

### Backup Settings

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| enabled | boolean | true | Enable backups |
| schedule | string | "0 3 * * *" | Cron schedule |
| retention_days | integer | 7 | Days to keep backups |
| compression | boolean | true | Enable compression |
| compression_level | integer | 6 | Compression level (1-9) |
| backup_path | string | "/backup/asl" | Backup storage path |

### Monitoring Settings

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| enabled | boolean | false | Enable monitoring |
| metrics_enabled | boolean | true | Enable metrics collection |
| metrics_port | integer | 9090 | Metrics HTTP port |
| health_check_interval | integer | 30 | Health check interval (seconds) |

## Environment Variables

ASL also respects the following environment variables:

```bash
# Override configuration file location
export ASL_CONFIG_PATH="/path/to/config.yaml"

# Set log level via environment
export ASL_LOG_LEVEL="DEBUG"

# Enable verbose output
export ASL_VERBOSE="1"

# Set cache directory
export ASL_CACHE_DIR="/tmp/my-cache"

# Disable color output
export ASL_NO_COLOR="1"

# Set Python interpreter path
export ASL_PYTHON="/usr/bin/python3.11"
```

## Validation

Validate your configuration before applying:

```bash
# Validate configuration file
./asl.sh config validate

# Show current configuration
./asl.sh config show

# Test configuration
./asl.sh config test
```

## Common Configuration Tasks

### Enable GPU Support

```bash
# Edit configuration
./asl.sh config edit

# Or set via command line
./asl.sh config --gpu-enabled
```

### Change Log Level

```bash
# Set to DEBUG
./asl.sh config --log-level DEBUG

# Or edit config file
./asl.sh config edit
```

### Set llama.cpp Service Options

```bash
# Change port
./asl.sh config --llama-cpp-port 9000

# Change model path
./asl.sh config --llama-cpp-model-path /custom/models

# Enable GPU layers
./asl.sh config --llama-cpp-n-gpu-layers 35
```

### Configure Docker

```bash
# Enable Docker Compose
./asl.sh config --docker-compose-enabled

# Set default memory limit
./asl.sh config --docker-default-memory 8g

# Set default CPU limit
./asl.sh config --docker-default-cpu 75%
```

### Configure Backups

```bash
# Change backup schedule
./asl.sh config --backup-schedule "0 4 * * *"

# Change retention period
./asl.sh config --backup-retention 30

# Enable compression
./asl.sh config --backup-compression
```

### Configure Cleanup

```bash
# Enable auto cleanup
./asl.sh config --cleanup-auto-run

# Change cleanup schedule
./asl.sh config --cleanup-schedule "0 3 * * *"

# Add directories to skip
./asl.sh config --cleanup-skip-directories "/important/data"
```

## Migration from Previous Versions

### Version 0.x to 1.0

If you're upgrading from version 0.x:

```bash
# Backup your current configuration
cp ~/.asl/config ~/.asl/config.backup

# Run migration
./asl.sh config migrate

# Review changes
./asl.sh config show

# Apply new configuration
./asl.sh config apply
```

### Configuration Schema Changes

The following configuration options have changed:

| Old Option | New Option | Migration |
|------------|------------|-----------|
| `log_level` | `general.log_level` | Move to `general` section |
| `docker_storage` | `docker.daemon_config.storage_driver` | Move to `docker.daemon_config` |
| `llama_port` | `services.llama-cpp.port` | Move to `services.llama-cpp` |
| `backup_path` | `backup.backup_path` | Move to `backup` section |
| `cleanup_schedule` | `cleanup.schedule` | Move to `cleanup` section |

## Troubleshooting Configuration Issues

### Configuration file not found

```bash
# Check if config exists
ls -la ~/.asl/config*

# Create default config
./asl.sh config create

# Set custom config path
export ASL_CONFIG_PATH="/path/to/config.yaml"
```

### Invalid configuration syntax

```bash
# Validate YAML syntax
./asl.sh config validate

# Check for syntax errors
python3 -c "import yaml; yaml.safe_load(open('~/.asl/config.yaml'))"

# Reset to defaults
./asl.sh config --reset
```

### Configuration not being applied

```bash
# Check if config file is being used
./asl.sh config show --file

# Verify file permissions
ls -la ~/.asl/config.yaml

# Restart ASL to apply changes
./asl.sh restart
```

## Additional Resources

- [Configuration Reference](./CONFIG.md) - Full reference
- [Usage Guide](./USAGE.md) - Command reference
- [Troubleshooting](./TROUBLESHOOTING.md) - Common issues
