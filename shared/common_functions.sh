#!/bin/bash
# shared/common_functions.sh
# Common utilities for ASL modules

# Default log file
LOG_FILE="${LOG_FILE:-/var/log/asl.log}"

# Logging functions
log_info() {
    local timestamp
    timestamp="$(date '+%Y-%m-%d %H:%M:%S')"
    echo "[$timestamp] [INFO] $*" | tee -a "$LOG_FILE"
}

log_error() {
    local timestamp
    timestamp="$(date '+%Y-%m-%d %H:%M:%S')"
    echo "[$timestamp] [ERROR] $*" | tee -a "$LOG_FILE" >&2
}

log_optimization() {
    local level="$1"
    local message="$2"
    local timestamp
    timestamp="$(date '+%Y-%m-%d %H:%M:%S')"
    echo "[$timestamp] [OPTIMIZE] [$level] $message" | tee -a "${LOG_FILE:-/var/log/asl.log}"
}
