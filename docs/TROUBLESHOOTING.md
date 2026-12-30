# Troubleshooting Guide

Common issues and their solutions for ASL (Agentic Linux Setup).

## Installation Issues

### "Permission denied" errors

**Problem:** Cannot install packages due to insufficient permissions.

**Solution:**
```bash
# Run as root
sudo ./asl.sh install --all

# Or use sudo for individual commands
sudo ./asl.sh install --python
```

### "Package already installed" errors

**Problem:** ASL detects packages are already installed.

**Solution:**
```bash
# Use --force flag to reinstall
./asl.sh install --force

# Or skip specific components
./asl.sh install --python --force
```

### "Module not found" errors

**Problem:** Python modules not found after installation.

**Solution:**
```bash
# Reinstall Python packages
./asl.sh install --python

# Check Python path
python3 -c "import sys; print(sys.path)"

# Reinstall specific package
pip3 install --force-reinstall <package-name>
```

## Docker Issues

### Docker daemon not starting

**Problem:** Docker daemon fails to start.

**Solution:**
```bash
# Check Docker status
./asl.sh docker status

# Check Docker logs
sudo journalctl -u docker.service

# Restart Docker
sudo systemctl restart docker

# Check Docker configuration
./asl.sh docker config
```

### "Cannot connect to Docker daemon"

**Problem:** Application cannot connect to Docker.

**Solution:**
```bash
# Check if Docker is running
sudo systemctl status docker

# Add user to docker group (if not already)
sudo usermod -aG docker $USER

# Log out and back in for group changes to take effect

# Check Docker socket exists
ls -la /var/run/docker.sock
```

### Docker Compose not found

**Problem:** Docker Compose command not available.

**Solution:**
```bash
# Install Docker Compose
./asl.sh install --docker

# Or install manually
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose
```

### "Port already in use" errors

**Problem:** Port already in use when starting Docker services.

**Solution:**
```bash
# Find what's using the port
sudo lsof -i :<port-number>

# Kill the process using the port
sudo kill -9 <process-id>

# Or use a different port in configuration
./asl.sh docker config --port <new-port>
```

## GPU/CUDA Issues

### "CUDA kernel launch failed" errors

**Problem:** GPU/CUDA not properly configured.

**Solution:**
```bash
# Check NVIDIA driver
nvidia-smi

# Check CUDA version
nvcc --version

# Reinstall GPU drivers
./asl.sh gpu install

# Verify CUDA is accessible
./asl.sh gpu check
```

### GPU not detected

**Problem:** GPU not detected by the system.

**Solution:**
```bash
# Check if GPU is detected
lspci | grep -i nvidia

# Check if NVIDIA kernel module is loaded
lsmod | grep nvidia

# Load NVIDIA module
sudo modprobe nvidia

# Check if GPU works
nvidia-smi
```

### "No module named 'torch'" errors

**Problem:** PyTorch not installed or not in Python path.

**Solution:**
```bash
# Install PyTorch with CUDA support
pip3 install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu128

# Or use ASL to install
./asl.sh install --python --ai-ml

# Check Python environment
python3 -c "import torch; print(torch.__version__)"
```

## Secrets Management Issues

### "Secret not found" errors

**Problem:** Required secret is missing.

**Solution:**
```bash
# List available secrets
./asl.sh secrets list

# Create a new secret
./asl.sh secrets create <secret-name> --value "<secret-value>"

# Verify secret
./asl.sh secrets get <secret-name>
```

### "Secret rotation failed" errors

**Problem:** Secret rotation process failed.

**Solution:**
```bash
# Check secret status
./asl.sh secrets status

# Rotate secret manually
./asl.sh secrets rotate <secret-name>

# Check logs
./asl.sh logs secrets
```

## Service Issues

### llama.cpp service not starting

**Problem:** llama.cpp systemd service fails to start.

**Solution:**
```bash
# Check service status
systemctl status llama-cpp

# Check service logs
journalctl -u llama-cpp

# Check service configuration
systemctl cat llama-cpp

# Verify llama.cpp is installed
./asl.sh agent status
```

### Service configuration errors

**Problem:** Service configuration has errors.

**Solution:**
```bash
# Validate service configuration
./asl.sh services validate

# View current configuration
./asl.sh services config

# Reset service configuration
./asl.sh services reset
```

## Cleanup Issues

### Cleanup removing important files

**Problem:** Cleanup process removes files you need.

**Solution:**
```bash
# Skip cleanup for specific directories
./asl.sh cleanup --skip <directory>

# Create a backup first
./asl.sh backup create

# Review what will be cleaned
./asl.sh cleanup --dry-run
```

## General Issues

### ASL script not found

**Problem:** Cannot find the ASL script.

**Solution:**
```bash
# Find the script
find /home -name "asl.sh" 2>/dev/null

# Check if it's in your path
which asl.sh

# Add to PATH
export PATH="$PATH:/home/username/projects/asl"
```

### Script hangs or doesn't respond

**Problem:** ASL script appears to hang.

**Solution:**
```bash
# Check if it's waiting for input
ps aux | grep asl.sh

# View what's happening in background
strace -p <process-id> 2>&1 | grep -i wait

# Kill and restart
killall asl.sh
./asl.sh --help
```

### Log files are too large

**Problem:** Log files consume too much disk space.

**Solution:**
```bash
# View logs with tail
./asl.sh logs --tail 100

# Rotate logs
./asl.sh logs rotate

# Clear old logs
./asl.sh logs clear --older-than 7d

# Adjust log retention
./asl.sh config --log-retention <days>
```

## Verification

### Verify ASL installation

**Solution:**
```bash
# Check ASL version
./asl.sh --version

# Verify all components
./asl.sh verify

# Check system compatibility
./asl.sh check
```

### Verify Docker setup

**Solution:**
```bash
# Run Docker health check
./asl.sh docker health

# Test Docker Compose
./asl.sh docker compose test

# Check Docker containers
./asl.sh docker containers
```

### Verify GPU setup

**Solution:**
```bash
# GPU health check
./asl.sh gpu health

# Check CUDA capabilities
./asl.sh gpu capabilities

# Verify PyTorch GPU support
./asl.sh gpu torch-check
```

## Getting Help

If you cannot resolve an issue using this guide:

1. **Check logs:**
   ```bash
   ./asl.sh logs --all
   ```

2. **Generate a diagnostic report:**
   ```bash
   ./asl.sh report
   ```

3. **View the full log file:**
   ```bash
   cat ~/.local/state/asl/asl.log
   ```

4. **Check the ASL version:**
   ```bash
   ./asl.sh --version
   ```

## Contributing Fixes

If you find a new issue or have a solution, please:

1. Document it in this file
2. Submit a pull request to the ASL repository
3. Include reproduction steps and solution
