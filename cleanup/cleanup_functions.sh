#!/bin/bash
# ASL - Cleanup Functions
# Handles cleanup of unused resources, containers, caches, etc.
#
# Library module: sourced by asl.sh. Do not execute directly.
# DRY_RUN is provided by asl.sh.

# Cleanup configuration
CLEAN_PIP_CACHE=false
CLEAN_DOCKER_CACHE=false
CLEAN_DOCKER_IMAGES=false
CLEAN_DOCKER_CONTAINERS=false
CLEAN_DOCKER_VOLUMES=false
CLEAN_LOGS=false
CLEAN_TEMP_FILES=false
CLEAN_UNUSED_PACKAGES=false

# Cleanup functions
cleanup_pip_cache() {
    log_setup "INFO" "Cleaning pip cache..."
    print_progress "Cleaning pip cache"
    
    if ! command -v pip3 &>/dev/null; then
        log_setup "WARN" "pip3 not found, skipping pip cache cleanup"
        return 0
    fi
    
    if [[ "$DRY_RUN" == true ]]; then
        log_setup "INFO" "[DRY-RUN] Would clean pip cache"
        return 0
    fi
    
    pip3 cache purge --quiet &>/dev/null
    
    print_success "Pip cache cleaned"
}

cleanup_docker_cache() {
    log_setup "INFO" "Cleaning Docker build cache..."
    print_progress "Cleaning Docker cache"
    
    if ! command -v docker &>/dev/null; then
        log_setup "WARN" "Docker not found, skipping Docker cache cleanup"
        return 0
    fi
    
    if [[ "$DRY_RUN" == true ]]; then
        log_setup "INFO" "[DRY-RUN] Would clean Docker build cache"
        return 0
    fi
    
    docker builder prune -f &>/dev/null
    docker system prune -f --volumes &>/dev/null || true
    
    print_success "Docker cache cleaned"
}

cleanup_docker_images() {
    log_setup "INFO" "Cleaning unused Docker images..."
    print_progress "Cleaning Docker images"
    
    if ! command -v docker &>/dev/null; then
        log_setup "WARN" "Docker not found, skipping Docker image cleanup"
        return 0
    fi
    
    if [[ "$DRY_RUN" == true ]]; then
        log_setup "INFO" "[DRY-RUN] Would clean unused Docker images"
        return 0
    fi
    
    docker image prune -af &>/dev/null
    
    print_success "Docker images cleaned"
}

cleanup_docker_containers() {
    log_setup "INFO" "Cleaning stopped Docker containers..."
    print_progress "Cleaning Docker containers"
    
    if ! command -v docker &>/dev/null; then
        log_setup "WARN" "Docker not found, skipping Docker container cleanup"
        return 0
    fi
    
    if [[ "$DRY_RUN" == true ]]; then
        log_setup "INFO" "[DRY-RUN] Would clean stopped Docker containers"
        return 0
    fi
    
    docker container prune -f &>/dev/null
    
    print_success "Docker containers cleaned"
}

cleanup_docker_volumes() {
    log_setup "INFO" "Cleaning unused Docker volumes..."
    print_progress "Cleaning Docker volumes"
    
    if ! command -v docker &>/dev/null; then
        log_setup "WARN" "Docker not found, skipping Docker volume cleanup"
        return 0
    fi
    
    if [[ "$DRY_RUN" == true ]]; then
        log_setup "INFO" "[DRY-RUN] Would clean unused Docker volumes"
        return 0
    fi
    
    docker volume prune -f &>/dev/null
    
    print_success "Docker volumes cleaned"
}

cleanup_logs() {
    log_setup "INFO" "Cleaning old log files..."
    print_progress "Cleaning logs"
    
    # Define log directories to clean
    local log_dirs=(
        "/var/log"
        "${HOME}/.local/share/llama-cpp/logs"
        "${HOME}/.cache"
    )
    
    for log_dir in "${log_dirs[@]}"; do
        if [[ -d "$log_dir" ]]; then
            log_setup "INFO" "Cleaning logs in $log_dir..."
            
            if [[ "$DRY_RUN" == true ]]; then
                log_setup "INFO" "[DRY-RUN] Would clean logs in $log_dir"
                continue
            fi
            
            # Clean logs older than 7 days
            find "$log_dir" -type f -name "*.log" -mtime +7 -delete 2>/dev/null || true
            find "$log_dir" -type f -name "*.log.*" -mtime +7 -delete 2>/dev/null || true
        fi
    done
    
    print_success "Logs cleaned"
}

cleanup_temp_files() {
    log_setup "INFO" "Cleaning temporary files..."
    print_progress "Cleaning temp files"
    
    if [[ "$DRY_RUN" == true ]]; then
        log_setup "INFO" "[DRY-RUN] Would clean temporary files"
        return 0
    fi
    
    # Clean temp files older than 1 day
    find /tmp -type f -mtime +1 -delete 2>/dev/null || true
    find /var/tmp -type f -mtime +1 -delete 2>/dev/null || true
    
    print_success "Temp files cleaned"
}

cleanup_unused_packages() {
    log_setup "INFO" "Cleaning unused packages..."
    print_progress "Cleaning unused packages"
    
    # Check if we're on Debian/Ubuntu (DISTRO is set by detect_distro in asl.sh)
    local distro="${DISTRO:-}"
    if [ -z "$distro" ]; then
        detect_distro
        distro="$DISTRO"
    fi
    
    case "$distro" in
        ubuntu|debian)
            if [[ "$DRY_RUN" == true ]]; then
                log_setup "INFO" "[DRY-RUN] Would run apt autoremove"
                return 0
            fi
            sudo apt autoremove --purge -y &>/dev/null
            print_success "Unused packages cleaned"
            ;;
        fedora|rhel|centos)
            if [[ "$DRY_RUN" == true ]]; then
                log_setup "INFO" "[DRY-RUN] Would run dnf autoremove"
                return 0
            fi
            sudo dnf autoremove -y &>/dev/null || sudo yum autoremove -y &>/dev/null || true
            print_success "Unused packages cleaned"
            ;;
        arch)
            if [[ "$DRY_RUN" == true ]]; then
                log_setup "INFO" "[DRY-RUN] Would run pacman -Rs"
                return 0
            fi
            # Intentional word splitting: pacman -Qtdq lists one orphan per line
            # shellcheck disable=SC2046
            sudo pacman -Rs $(pacman -Qtdq) &>/dev/null || true
            print_success "Unused packages cleaned"
            ;;
        *)
            log_setup "WARN" "Unknown distro, skipping package cleanup"
            ;;
    esac
}

cleanup_oras_cache() {
    log_setup "INFO" "Cleaning oras cache..."
    print_progress "Cleaning oras cache"
    
    if ! command -v oras &>/dev/null; then
        log_setup "WARN" "oras not found, skipping oras cache cleanup"
        return 0
    fi
    
    if [[ "$DRY_RUN" == true ]]; then
        log_setup "INFO" "[DRY-RUN] Would clean oras cache"
        return 0
    fi
    
    # Clean oras cache
    rm -rf ~/.cache/oras 2>/dev/null || true
    
    print_success "Oras cache cleaned"
}

cleanup_buildah() {
    log_setup "INFO" "Cleaning Buildah resources..."
    print_progress "Cleaning Buildah"
    
    if ! command -v buildah &>/dev/null; then
        log_setup "WARN" "Buildah not found, skipping Buildah cleanup"
        return 0
    fi
    
    if [[ "$DRY_RUN" == true ]]; then
        log_setup "INFO" "[DRY-RUN] Would clean Buildah resources"
        return 0
    fi
    
    # Clean unused images
    buildah rm -a 2>/dev/null || true
    
    print_success "Buildah resources cleaned"
}

cleanup_skopeo() {
    log_setup "INFO" "Cleaning Skopeo cache..."
    print_progress "Cleaning Skopeo cache"
    
    if ! command -v skopeo &>/dev/null; then
        log_setup "WARN" "Skopeo not found, skipping Skopeo cache cleanup"
        return 0
    fi
    
    if [[ "$DRY_RUN" == true ]]; then
        log_setup "INFO" "[DRY-RUN] Would clean Skopeo cache"
        return 0
    fi
    
    # Clean Skopeo cache
    rm -rf ~/.cache/skopeo 2>/dev/null || true
    
    print_success "Skopeo cache cleaned"
}

cleanup_crunch() {
    log_setup "INFO" "Cleaning CRUN resources..."
    print_progress "Cleaning CRUN"
    
    if ! command -v crun &>/dev/null; then
        log_setup "WARN" "CRUN not found, skipping CRUN cleanup"
        return 0
    fi
    
    if [[ "$DRY_RUN" == true ]]; then
        log_setup "INFO" "[DRY-RUN] Would clean CRUN resources"
        return 0
    fi
    
    # Clean CRUN containers
    crun rm -a 2>/dev/null || true
    
    print_success "CRUN resources cleaned"
}

full_cleanup() {
    log_setup "INFO" "Starting full cleanup..."
    print_progress "Full cleanup"
    
    # Set all cleanup flags to true
    CLEAN_PIP_CACHE=true
    CLEAN_DOCKER_CACHE=true
    CLEAN_DOCKER_IMAGES=true
    CLEAN_DOCKER_CONTAINERS=true
    CLEAN_DOCKER_VOLUMES=true
    CLEAN_LOGS=true
    CLEAN_TEMP_FILES=true
    CLEAN_UNUSED_PACKAGES=true
    CLEAN_ORAS=true
    CLEAN_BUILDAH=true
    CLEAN_CRUNCH=true
    
    # Perform all cleanup operations
    cleanup_pip_cache
    cleanup_docker_cache
    cleanup_docker_images
    cleanup_docker_containers
    cleanup_docker_volumes
    cleanup_logs
    cleanup_temp_files
    cleanup_unused_packages
    cleanup_oras_cache
    cleanup_buildah
    cleanup_crunch
    
    print_success "Full cleanup completed"
}

# Main function to handle cleanup-related commands
asl_cleanup() {
    local command="${1:-}"
    shift || true
    
    case "$command" in
        pip-cache)
            cleanup_pip_cache
            ;;
        docker-cache)
            cleanup_docker_cache
            ;;
        docker-images)
            cleanup_docker_images
            ;;
        docker-containers)
            cleanup_docker_containers
            ;;
        docker-volumes)
            cleanup_docker_volumes
            ;;
        logs)
            cleanup_logs
            ;;
        temp)
            cleanup_temp_files
            ;;
        packages)
            cleanup_unused_packages
            ;;
        oras)
            cleanup_oras_cache
            ;;
        buildah)
            cleanup_buildah
            ;;
        crunch)
            cleanup_crunch
            ;;
        full)
            full_cleanup
            ;;
        --dry-run)
            DRY_RUN=true
            if [[ -n "$command" && "$command" != "--dry-run" ]]; then
                case "$command" in
                    pip-cache) cleanup_pip_cache ;;
                    docker-cache) cleanup_docker_cache ;;
                    docker-images) cleanup_docker_images ;;
                    docker-containers) cleanup_docker_containers ;;
                    docker-volumes) cleanup_docker_volumes ;;
                    logs) cleanup_logs ;;
                    temp) cleanup_temp_files ;;
                    packages) cleanup_unused_packages ;;
                    oras) cleanup_oras_cache ;;
                    buildah) cleanup_buildah ;;
                    crunch) cleanup_crunch ;;
                    full) full_cleanup ;;
                    *)
                        log_setup "ERROR" "Unknown command: $command"
                        return 1
                        ;;
                esac
            fi
            ;;
        *)
            log_setup "ERROR" "Unknown cleanup command: $command"
            cat << 'EOF'
Available cleanup commands:
- pip-cache: Clean pip cache
- docker-cache: Clean Docker build cache
- docker-images: Clean unused Docker images
- docker-containers: Clean stopped Docker containers
- docker-volumes: Clean unused Docker volumes
- logs: Clean old log files
- temp: Clean temporary files
- packages: Clean unused packages
- oras: Clean oras cache
- buildah: Clean Buildah resources
- crunch: Clean CRUN resources
- full: Perform full cleanup
- --dry-run: Show what would be cleaned without actually cleaning

Examples:
  asl_cleanup full
  asl_cleanup --dry-run full
  asl_cleanup docker-images
  asl_cleanup --dry-run docker-images
EOF
            return 1
            ;;
    esac
}
