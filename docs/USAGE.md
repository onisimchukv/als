# Usage Guide

Complete reference for all ASL commands and options.

## Main Commands

```
./asl.sh <command> [options]
```

## Available Commands

### `setup`

Initialize the environment and create necessary directories.

```bash
./asl.sh setup [options]
```

**Options:**
- `--force`: Force setup even if already configured
- `--skip-validation`: Skip environment validation
- `--skip-backup`: Skip creating backup before setup

**Example:**
```bash
./asl.sh setup --force
```

---

### `install`

Install packages and configure the environment.

```bash
./asl.sh install [options]
```

**Options:**

| Option | Description |
|--------|-------------|
| `--all` | Install all components |
| `--minimal` | Install only essential packages |
| `--python` | Install Python and AI/ML libraries |
| `--docker` | Configure Docker and related tools |
| `--gpu` | Install GPU/CUDA drivers and tools |
| `--agents` | Install agent frameworks |
| `--dev-tools` | Install development tools |
| `--monitoring` | Install monitoring tools |
| `--force` | Force reinstallation of packages |
| `--dry-run` | Show what would be installed without installing |

**Short Options:**
- `-a` = `--all`
- `-m` = `--minimal`
- `-p` = `--python`
- `-d` = `--docker`
- `-g` = `--gpu`
- `-A` = `--agents`
- `-t` = `--dev-tools`
- `-M` = `--monitoring`

**Examples:**
```bash
# Install everything
./asl.sh install --all

# Install Python and Docker only
./asl.sh install --python --docker

# Show what would be installed
./asl.sh install --gpu --dry-run
```

---

### `secrets`

Manage secrets and credentials.

```bash
./asl.sh secrets <subcommand> [options]
```

**Subcommands:**

| Command | Description |
|---------|-------------|
| `init` | Initialize secrets directory |
| `rotate` | Rotate all secrets |
| `add` | Add a new secret |
| `remove` | Remove a secret |
| `list` | List all secrets |
| `export` | Export secrets (encrypted) |
| `import` | Import secrets from file |
| `validate` | Validate secrets configuration |

**Options:**
- `--name`: Secret name (for add/remove)
- `--value`: Secret value (for add)
- `--file`: File containing secrets (for import)
- `--format`: Export format (json, env, yaml)

**Examples:**
```bash
# Initialize secrets
./asl.sh secrets init

# Add a secret
./asl.sh secrets add --name OPENAI_API_KEY --value sk-xxx

# Rotate all secrets
./asl.sh secrets rotate

# List all secrets
./asl.sh secrets list

# Export secrets as JSON
./asl.sh secrets export --format json
```

---

### `services`

Manage systemd services.

```bash
./asl.sh services <subcommand> [options]
```

**Subcommands:**

| Command | Description |
|---------|-------------|
| `enable` | Enable and start llama.cpp service |
| `disable` | Disable and stop llama.cpp service |
| `status` | Check service status |
| `restart` | Restart the service |
| `logs` | View service logs |
| `config` | View or edit service configuration |

**Examples:**
```bash
# Enable service
./asl.sh services enable

# Check status
./asl.sh services status

# View logs
./asl.sh services logs
```

---

### `agents`

Manage agent frameworks.

```bash
./asl.sh agents <subcommand> [options]
```

**Subcommands:**

| Command | Description |
|---------|-------------|
| `install` | Install all agent frameworks |
| `uninstall` | Uninstall all agent frameworks |
| `list` | List installed frameworks |
| `info` | Show information about a framework |

**Options:**
- `--framework`: Specific framework name
- `--version`: Specific version to install
- `--dry-run`: Show what would be installed

**Frameworks:**
- `autogen` - Microsoft AutoGen
- `langchain` - LangChain
- `crewai` - CrewAI
- `chatgpt-next-web` - ChatGPT Next Web tools

**Examples:**
```bash
# Install all frameworks
./asl.sh agents install

# Install specific framework
./asl.sh agents install --framework autogen

# List installed frameworks
./asl.sh agents list
```

---

### `cleanup`

Clean up unused resources.

```bash
./asl.sh cleanup [options]
```

**Options:**
- `--dry-run`: Show what would be cleaned
- `--containers`: Remove unused containers
- `--images`: Remove unused images
- `--volumes`: Remove unused volumes
- `--caches`: Remove cache files
- `--logs`: Remove old logs
- `--all`: Clean all categories
- `--keep-recent`: Keep recent backups/images

**Examples:**
```bash
# Dry run to see what would be cleaned
./asl.sh cleanup --dry-run

# Clean only containers and images
./asl.sh cleanup --containers --images

# Full cleanup
./asl.sh cleanup --all
```

---

### `docker`

Manage Docker configuration.

```bash
./asl.sh docker <subcommand> [options]
```

**Subcommands:**

| Command | Description |
|---------|-------------|
| `setup` | Set up Docker |
| `status` | Check Docker status |
| `restart` | Restart Docker daemon |
| `prune` | Prune Docker resources |
| `config` | View Docker configuration |

**Examples:**
```bash
# Setup Docker
./asl.sh docker setup

# Check status
./asl.sh docker status

# Prune all unused resources
./asl.sh docker prune
```

---

### `gpu`

Manage GPU and CUDA setup.

```bash
./asl.sh gpu <subcommand> [options]
```

**Subcommands:**

| Command | Description |
|---------|-------------|
| `detect` | Detect GPU and CUDA |
| `install` | Install GPU drivers |
| `status` | Check GPU status |
| `test` | Test GPU functionality |

**Examples:**
```bash
# Detect GPU
./asl.sh gpu detect

# Install drivers
./asl.sh gpu install

# Check status
./asl.sh gpu status
```

---

### `config`

Manage configuration.

```bash
./asl.sh config <subcommand> [options]
```

**Subcommands:**

| Command | Description |
|---------|-------------|
| `view` | View current configuration |
| `edit` | Edit configuration |
| `validate` | Validate configuration |
| `get` | Get a specific setting |
| `set` | Set a specific setting |

**Options:**
- `--key`: Configuration key (for get/set)
- `--value`: Configuration value (for set)

**Examples:**
```bash
# View configuration
./asl.sh config view

# Edit configuration
./asl.sh config edit

# Get a specific setting
./asl.sh config get LOG_LEVEL

# Set a setting
./asl.sh config set LOG_LEVEL DEBUG
```

---

### `backup`

Manage backups.

```bash
./asl.sh backup <subcommand> [options]
```

**Subcommands:**

| Command | Description |
|---------|-------------|
| `create` | Create a new backup |
| `list` | List all backups |
| `restore` | Restore from a backup |
| `delete` | Delete a backup |
| `latest` | Show latest backup info |

**Options:**
- `--keep`: Number of backups to keep
- `--exclude`: Files/dirs to exclude

**Examples:**
```bash
# Create backup
./asl.sh backup create

# List backups
./asl.sh backup list

# Restore from backup
./asl.sh backup restore --name backup-2024-01-15
```

---

### `logs`

View logs.

```bash
./asl.sh logs [options]
```

**Options:**
- `--setup`: Show setup logs
- `--install`: Show installation logs
- `--all`: Show all logs
- `--recent`: Show recent logs (last 100 lines)
- `--follow`: Follow logs in real-time
- `--level`: Filter by log level

**Examples:**
```bash
# View recent setup logs
./asl.sh logs --setup --recent

# Follow installation logs
./asl.sh logs --install --follow
```

---

### `status`

Show system status.

```bash
./asl.sh status [options]
```

**Options:**
- `--verbose`: Show detailed information
- `--json`: Output in JSON format

**Example:**
```bash
./asl.sh status --verbose
```

---

### `uninstall`

Uninstall ASL and its components.

```bash
./asl.sh uninstall [options]
```

**Options:**
- `--all`: Remove all components
- `--minimal`: Remove only ASL repository
- `--keep-secrets`: Keep secrets after uninstall
- `--dry-run`: Show what would be removed

**Examples:**
```bash
# Remove everything
./asl.sh uninstall --all

# Keep secrets
./asl.sh uninstall --all --keep-secrets

# Dry run
./asl.sh uninstall --all --dry-run
```

---

### `help`

Show help information.

```bash
./asl.sh help [command]
```

**Examples:**
```bash
# Show all commands
./asl.sh help

# Show help for specific command
./asl.sh help secrets
./asl.sh help install
```

---

## Global Options

All commands support these global options:

| Option | Description |
|--------|-------------|
| `-h, --help` | Show help message |
| `-v, --verbose` | Enable verbose output |
| `--debug` | Enable debug mode |
| `--quiet` | Suppress non-essential output |
| `--dry-run` | Show what would be done without doing it |
| `--force` | Force operation even if conditions aren't met |

---

## Logging

ASL uses multiple log levels:

- **DEBUG**: Detailed debugging information
- **INFO**: General information about operations
- **WARN**: Warning messages about potential issues
- **ERROR**: Error messages

Set the log level using:

```bash
export ASL_LOG_LEVEL=DEBUG
```

Or use the `--debug` flag:

```bash
./asl.sh install --debug
```

Logs are stored in `~/projects/asl/logs/`.

---

## Exit Codes

ASL uses standard exit codes:

| Code | Meaning |
|------|---------|
| 0 | Success |
| 1 | General error |
| 2 | Invalid arguments |
| 3 | Configuration error |
| 4 | Permission denied |
| 5 | Resource not found |

---

## Tips

1. **Use `--dry-run`**: Always test with `--dry-run` before making changes
2. **Check status first**: Run `./asl.sh status` to see what's installed
3. **Review logs**: Check logs after operations to catch issues
4. **Backup before**: Always create a backup before major changes
5. **Use verbose mode**: Enable `--verbose` for detailed output during troubleshooting
