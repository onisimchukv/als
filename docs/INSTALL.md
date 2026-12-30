# Installation Guide

This guide covers all aspects of installing and configuring ASL on your Linux system.

## Prerequisites

### System Requirements

- **Disk Space**: Minimum 10GB (20GB+ recommended for AI/ML workloads)
- **RAM**: Minimum 8GB (16GB+ recommended)
- **CPU**: 4+ cores recommended
- **GPU**: NVIDIA GPU with CUDA support (optional but recommended for ML workloads)

### Supported Distributions

- **Ubuntu**: 20.04 LTS, 22.04 LTS, 24.04 LTS
- **Debian**: 10 (Buster), 11 (Bullseye), 12 (Bookworm)
- **RHEL**: 8, 9
- **CentOS**: 8, 9
- **Fedora**: 36+, 38, 39, 40
- **Arch Linux**: Latest
- **openSUSE**: Tumbleweed, 15.5+

## Quick Installation

### Basic Setup

```bash
cd ~/projects/asl
./asl.sh install --all
```

This will:
- Install base development packages
- Set up Python environment with AI/ML libraries
- Configure Docker
- Set up GPU/CUDA if available
- Install agent frameworks

### Minimal Setup

```bash
cd ~/projects/asl
./asl.sh install --minimal
```

This installs only the essential packages without AI/ML libraries or agent frameworks.

## Detailed Installation

### Step 1: Clone the Repository

```bash
cd ~/projects
git clone https://github.com/onisimchukv/asl.git
cd asl
```

### Step 2: Run the Setup Script

```bash
./asl.sh setup
```

This validates your environment and creates necessary directories.

### Step 3: Install Packages

```bash
# Install all components
./asl.sh install --all

# Install specific components
./asl.sh install --python
./asl.sh install --docker
./asl.sh install --gpu
./asl.sh install --agents
```

### Step 4: Configure Secrets (Optional)

```bash
./asl.sh secrets init
```

This creates an encrypted secrets directory at `~/.local/share/asl/secrets/`.

### Step 5: Set Up llama.cpp Service (Optional)

```bash
./asl.sh services enable
```

This creates and enables the `asl-llama-cpp` systemd service.

### Step 6: Install Agent Frameworks (Optional)

```bash
./asl.sh agents install
```

This installs popular agent frameworks like AutoGen and LangChain.

### Step 7: Run Cleanup (Optional)

```bash
./asl.sh cleanup --dry-run
```

Check what would be cleaned without actually doing it.

## Command Reference

### Installation Options

```
--all              Install all components
--minimal          Install only essential packages
--python           Install Python and AI/ML libraries
--docker           Configure Docker and related tools
--gpu              Install GPU/CUDA drivers and tools
--agents           Install agent frameworks
--dev-tools        Install development tools
--monitoring       Install monitoring tools
```

### Short Options

```
-a                  Install all components
-m                  Install minimal setup
-p                  Install Python/AI/ML
-d                  Install Docker tools
-g                  Install GPU support
-A                  Install agents
-t                  Install dev tools
-M                  Install monitoring
```

## Post-Installation Verification

### Check Installation Status

```bash
./asl.sh status
```

This will show:
- Installed components
- Python version and packages
- Docker status
- GPU/CUDA availability
- Service status

### Validate Configuration

```bash
./asl.sh config validate
```

This validates your configuration file for errors.

### View Logs

```bash
# View setup logs
./asl.sh logs setup

# View install logs
./asl.sh logs install

# View all logs
./asl.sh logs
```

## Troubleshooting Installation

See **[TROUBLESHOOTING.md](./TROUBLESHOOTING.md)** for common issues and solutions.

## Next Steps

After installation:

1. **Configure Secrets**: Set up encrypted secrets storage
2. **Enable Services**: Start llama.cpp service
3. **Install Frameworks**: Add agent frameworks as needed
4. **Test Environment**: Run sample projects from `examples/`

## Uninstallation

To remove ASL and all installed components:

```bash
./asl.sh uninstall --all
```

This will:
- Remove all installed packages
- Disable and remove systemd services
- Clean up configuration files
- Remove secrets (unless --keep-secrets is specified)

## Manual Updates

To update ASL to a newer version:

```bash
cd ~/projects/asl
git pull origin main

# Re-run setup with --force to apply updates
./asl.sh setup --force

# Re-run installation for any new dependencies
./asl.sh install --force
```

## Backup Your Configuration

Before making major changes, backup your configuration:

```bash
./asl.sh backup create
```

This creates a backup in `~/projects/asl/backups/`.

## Environment Variables

ASL respects the following environment variables:

```bash
# Disable prompts during installation
export ASL_NONINTERACTIVE=true

# Set log level
export ASL_LOG_LEVEL=DEBUG  # DEBUG, INFO, WARN, ERROR

# Set backup directory
export ASL_BACKUP_DIR=~/backups/asl

# Enable verbose output
export ASL_VERBOSE=true
```

## Tips and Best Practices

1. **Use `--dry-run`**: Always test with `--dry-run` before making changes
2. **Backup First**: Create backups before major installations
3. **Check Logs**: Review logs after installation to catch issues
4. **Version Pinning**: AI/ML libraries are version-pinned for reproducibility
5. **Secrets Rotation**: Regularly rotate secrets using `./asl.sh secrets rotate`

## Security Considerations

- Secrets are encrypted and stored in `~/.local/share/asl/secrets/`
- Use strong encryption keys for secrets
- Regularly rotate API keys and credentials
- Keep ASL updated to the latest version
- Review and restrict service permissions

## Getting Help

If you encounter issues:

1. Check the logs in `~/projects/asl/logs/`
2. Review the troubleshooting guide
3. Search for issues on GitHub
4. Open a new issue with detailed error messages
