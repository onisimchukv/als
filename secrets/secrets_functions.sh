#!/bin/bash
# ASL - Secrets Management Functions
# Handles secrets encryption, storage, and rotation
#
# Library module: sourced by asl.sh. Do not execute directly.

# Secrets directory (SECRETS_DIR is a global provided by asl.sh)
# shellcheck disable=SC2153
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
    date +%s > "$LAST_ROTATION_FILE"
    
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
# Two-phase rotation: all secrets are decrypted with the current key first,
# then the master key is regenerated, then everything is re-encrypted.
# (The previous one-by-one approach corrupted secrets: regenerating the key
# mid-loop made the remaining ciphertexts undecryptable.)
rotate_secrets() {
    local secrets_dir="$1"
    local dry_run="${2:-false}"

    if [ -z "$secrets_dir" ]; then
        secrets_dir="$SECRETS_DIR"
    fi

    if [ ! -d "$secrets_dir" ]; then
        log_setup "ERROR" "Secrets directory '${secrets_dir}' not found"
        return 1
    fi

    local encrypted_file name decrypted
    local -a names=() decrypted_values=()

    # Phase 1: decrypt everything with the current key
    for encrypted_file in "${secrets_dir}"/*.enc; do
        [ -f "$encrypted_file" ] || continue
        name="$(basename "$encrypted_file" .enc)"

        if [ "$dry_run" = true ]; then
            log_setup "INFO" "[DRY RUN] Would rotate: ${name}"
            continue
        fi

        if ! decrypted="$(decrypt_secret "$(cat "$encrypted_file")")"; then
            log_setup "ERROR" "Failed to decrypt secret '${name}' with current key; aborting rotation"
            return 1
        fi

        names+=("$name")
        decrypted_values+=("$decrypted")
    done

    if [ "$dry_run" = true ]; then
        print_success "Secrets rotation dry run complete"
        return 0
    fi

    if [ ${#names[@]} -eq 0 ]; then
        log_setup "INFO" "No secrets to rotate"
        return 0
    fi

    # Phase 2: generate the new master key
    generate_master_key

    # Phase 3: re-encrypt every secret with the new key
    local i
    for ((i = 0; i < ${#names[@]}; i++)); do
        name="${names[$i]}"
        encrypted_file="${secrets_dir}/${name}.enc"

        local new_encrypted
        new_encrypted="$(encrypt_secret "${decrypted_values[$i]}")"

        echo "$new_encrypted" > "$encrypted_file"
        chmod 600 "$encrypted_file"

        log_setup "INFO" "Rotated: ${name}"
    done

    # Update rotation timestamp
    date +%s > "$LAST_ROTATION_FILE"

    print_success "Secrets rotation completed: ${#names[@]} secrets processed"
    return 0
}

# Backup secrets
backup_secrets() {
    log_setup "INFO" "Backing up secrets..."
    print_progress "Creating secrets backup"
    
    local backup_dir="$1"
    local timestamp
    timestamp=$(date +%Y%m%d_%H%M%S)
    
    if [ -z "$backup_dir" ]; then
        # BACKUP_DIR is provided by asl.sh (single source of truth for paths)
        backup_dir="${BACKUP_DIR}"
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
