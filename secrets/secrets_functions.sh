#!/bin/bash
# ASL - Secrets Management Functions
# Handles secrets encryption, storage, and rotation

set -euo pipefail

# Source parent scripts
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/asl.sh"
source "${SCRIPT_DIR}/setup/setup_functions.sh"

# Secrets directory
SECRETS_DIR="${HOME}/.asl/secrets"
MASTER_KEY_FILE="${SECRETS_DIR}/master.key"
LAST_ROTATION_FILE="${SECRETS_DIR}/last_rotation.txt"

# Initialize secrets directory
init_secrets() {
    log_setup "INFO" "Initializing secrets directory..."
    
    # Create secrets directory
    mkdir -p "$SECRETS_DIR"
    
    # Check if master key exists
    if [ ! -f "$MASTER_KEY_FILE" ]; then
        generate_master_key
    fi
    
    # Set secure permissions
    chmod 700 "$SECRETS_DIR"
    chmod 600 "$MASTER_KEY_FILE"
    
    print_success "Secrets directory initialized"
}

# Generate master encryption key
generate_master_key() {
    log_setup "INFO" "Generating master encryption key..."
    
    # Generate a 32-byte random key
    openssl rand -hex 32 > "$MASTER_KEY_FILE"
    
    # Set secure permissions
    chmod 600 "$MASTER_KEY_FILE"
    
    # Record rotation timestamp
    echo "$(date +%s)" > "$LAST_ROTATION_FILE"
    
    log_setup "INFO" "Master key generated securely"
    print_success "Master key generated"
}

# Encrypt a secret
encrypt_secret() {
    local plaintext="$1"
    local key
    
    # Read master key
    if [ ! -f "$MASTER_KEY_FILE" ]; then
        log_setup "ERROR" "Master key not found. Run secrets_init first."
        return 1
    fi
    
    key=$(cat "$MASTER_KEY_FILE")
    
    # Encrypt using AES-256-CBC
    echo -n "$plaintext" | openssl enc -aes-256-cbc -salt -pbkdf2 -pass pass:"$key" -base64
    
    return 0
}

# Decrypt a secret
decrypt_secret() {
    local encrypted="$1"
    local key
    
    # Read master key
    if [ ! -f "$MASTER_KEY_FILE" ]; then
        log_setup "ERROR" "Master key not found. Run secrets_init first."
        return 1
    fi
    
    key=$(cat "$MASTER_KEY_FILE")
    
    # Decrypt using AES-256-CBC
    echo -n "$encrypted" | openssl enc -aes-256-cbc -d -salt -pbkdf2 -pass pass:"$key" -base64
    
    return 0
}

# Store a secret
store_secret() {
    local name="$1"
    local value="$2"
    
    if [ -z "$name" ] || [ -z "$value" ]; then
        log_setup "ERROR" "Secret name and value required"
        return 1
    fi
    
    # Encrypt the value
    local encrypted
    encrypted=$(encrypt_secret "$value")
    
    # Store in encrypted file
    echo "$encrypted" > "${SECRETS_DIR}/${name}.enc"
    
    # Set secure permissions
    chmod 600 "${SECRETS_DIR}/${name}.enc"
    
    log_setup "INFO" "Secret '${name}' stored securely"
    
    return 0
}

# Retrieve a secret
retrieve_secret() {
    local name="$1"
    
    if [ -z "$name" ]; then
        log_setup "ERROR" "Secret name required"
        return 1
    fi
    
    local encrypted_file="${SECRETS_DIR}/${name}.enc"
    
    if [ ! -f "$encrypted_file" ]; then
        log_setup "ERROR" "Secret '${name}' not found"
        return 1
    fi
    
    # Decrypt and output
    local encrypted
    encrypted=$(cat "$encrypted_file")
    decrypt_secret "$encrypted"
    
    return 0
}

# List all secrets
list_secrets() {
    log_setup "INFO" "Listing stored secrets..."
    
    if [ ! -d "$SECRETS_DIR" ]; then
        log_setup "ERROR" "Secrets directory not found"
        return 1
    fi
    
    echo "Stored secrets:"
    echo "--------------"
    
    for file in "${SECRETS_DIR}"/*.enc; do
        if [ -f "$file" ]; then
            local name
            name=$(basename "$file" .enc)
            echo "  - ${name}"
        fi
    done
    
    return 0
}

# Delete a secret
delete_secret() {
    local name="$1"
    
    if [ -z "$name" ]; then
        log_setup "ERROR" "Secret name required"
        return 1
    fi
    
    local encrypted_file="${SECRETS_DIR}/${name}.enc"
    
    if [ ! -f "$encrypted_file" ]; then
        log_setup "ERROR" "Secret '${name}' not found"
        return 1
    fi
    
    # Securely delete the file
    shred -u "$encrypted_file" 2>/dev/null || rm -f "$encrypted_file"
    
    log_setup "INFO" "Secret '${name}' deleted securely"
    
    return 0
}

# Rotate secrets
rotate_secrets() {
    log_setup "INFO" "Starting secrets rotation..."
    print_progress "Rotating all secrets"
    
    local secrets_dir="$1"
    local dry_run="${2:-false}"
    
    if [ -z "$secrets_dir" ]; then
        secrets_dir="$SECRETS_DIR"
    fi
    
    if [ ! -d "$secrets_dir" ]; then
        log_setup "ERROR" "Secrets directory '${secrets_dir}' not found"
        return 1
    fi
    
    local rotated_count=0
    local errors=0
    
    # Find all encrypted files
    for encrypted_file in "${secrets_dir}"/*.enc; do
        if [ -f "$encrypted_file" ]; then
            local name
            name=$(basename "$encrypted_file" .enc)
            
            log_setup "INFO" "Rotating secret: ${name}"
            
            if [ "$dry_run" = true ]; then
                log_setup "INFO" "[DRY RUN] Would rotate: ${name}"
                ((rotated_count++))
            else
                # Generate new master key
                generate_master_key
                
                # Decrypt old secret with old key
                local encrypted
                encrypted=$(cat "$encrypted_file")
                
                # For now, we keep the same key, but in production you'd need
                # a key management system to handle key rotation properly
                local decrypted
                decrypted=$(decrypt_secret "$encrypted")
                
                # Re-encrypt with new key
                local new_encrypted
                new_encrypted=$(encrypt_secret "$decrypted")
                
                # Replace the encrypted file
                echo "$new_encrypted" > "$encrypted_file"
                chmod 600 "$encrypted_file"
                
                log_setup "INFO" "Rotated: ${name}"
                ((rotated_count++))
            fi
        fi
    done
    
    # Update rotation timestamp
    echo "$(date +%s)" > "$LAST_ROTATION_FILE"
    
    if [ $errors -eq 0 ]; then
        print_success "Secrets rotation completed: ${rotated_count} secrets processed"
        return 0
    else
        log_setup "ERROR" "Secrets rotation completed with ${errors} errors"
        return 1
    fi
}

# Backup secrets
backup_secrets() {
    log_setup "INFO" "Backing up secrets..."
    print_progress "Creating secrets backup"
    
    local backup_dir="$1"
    local timestamp
    timestamp=$(date +%Y%m%d_%H%M%S)
    
    if [ -z "$backup_dir" ]; then
        backup_dir="${HOME}/.asl/backups"
    fi
    
    mkdir -p "$backup_dir"
    
    local backup_file="${backup_dir}/secrets_${timestamp}.tar.gz"
    
    # Create backup
    tar -czf "$backup_file" -C "$SECRETS_DIR" .
    
    # Set secure permissions on backup
    chmod 600 "$backup_file"
    
    log_setup "INFO" "Secrets backed up to: ${backup_file}"
    
    print_success "Secrets backup created"
    
    return 0
}

# Restore secrets from backup
restore_secrets() {
    local backup_file="$1"
    
    if [ -z "$backup_file" ]; then
        log_setup "ERROR" "Backup file required"
        return 1
    fi
    
    if [ ! -f "$backup_file" ]; then
        log_setup "ERROR" "Backup file not found: ${backup_file}"
        return 1
    fi
    
    local backup_dir
    backup_dir=$(dirname "$backup_file")
    
    # Extract backup
    tar -xzf "$backup_file" -C "$backup_dir"
    
    # Set secure permissions
    chmod 700 "$backup_dir"
    find "$backup_dir" -name "*.enc" -exec chmod 600 {} \;
    
    log_setup "INFO" "Secrets restored from: ${backup_file}"
    
    print_success "Secrets restored successfully"
    
    return 0
}

# Check secrets rotation status
check_rotation_status() {
    log_setup "INFO" "Checking secrets rotation status..."
    
    if [ ! -f "$LAST_ROTATION_FILE" ]; then
        log_setup "WARN" "No rotation history found"
        return 1
    fi
    
    local last_rotation
    last_rotation=$(cat "$LAST_ROTATION_FILE")
    local current_time
    current_time=$(date +%s)
    local hours_since_rotation=$(( (current_time - last_rotation) / 3600 ))
    
    log_setup "INFO" "Last rotation: ${hours_since_rotation} hours ago"
    
    if [ $hours_since_rotation -gt 24 ]; then
        log_setup "WARN" "Secrets haven't been rotated in ${hours_since_rotation} hours"
        return 1
    fi
    
    print_success "Secrets rotation status: OK"
    
    return 0
}

# Main secrets setup function
main_secrets_setup() {
    log_setup "INFO" "Starting secrets setup..."
    
    init_secrets
    
    print_success "Secrets setup completed!"
}
