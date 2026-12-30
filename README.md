# ASL - Agentic Linux Setup

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![ShellCheck](https://img.shields.io/badge/shellcheck-passing-brightgreen)](https://www.shellcheck.net/)
[![Bash](https://img.shields.io/badge/bash-%3E%3D%204.2-blue)](https://www.gnu.org/software/bash/)
[![GitHub](https://img.shields.io/github/license/onisimchukv/asl)](LICENSE)

**One-command setup for local agent development environments**

ASL (Agentic Linux Setup) provides a streamlined, one-command installation for setting up local development environments optimized for AI/ML agent development. It handles everything from system packages to GPU configuration with a single script.

## ✨ Features

### 🚀 Core Setup
- **Multi-Distro Support**: Ubuntu, Debian, RHEL, CentOS, Arch, openSUSE
- **Package Installation**: Essential development tools and dependencies
- **Python Environment**: Version-pinned AI/ML libraries (Python 3.10-3.13)
- **Docker Configuration**: Docker, Compose, Containerd, Buildah, Skopeo, CRUN

### 🎮 Advanced Features
- **GPU/CUDA Setup**: Auto-detect and configure NVIDIA, AMD, and Intel GPUs
- **Hardware Optimization**: Filesystem and kernel tuning for AI workloads
- **Secrets Management**: Encrypted secrets storage with rotation support
- **Agent Frameworks**: AutoGen, LangChain, and other frameworks
- **Systemd Services**: llama.cpp autostart on boot
- **Cleanup Utilities**: Remove unused resources and caches

### 🔒 Security & Best Practices
- Strict error handling (`set -euo pipefail`)
- Comprehensive logging (DEBUG, INFO, WARN, ERROR)
- Configuration backup and resume capability
- Version compatibility checks
- Configuration validation

## 📦 Quick Start

### Installation

```bash
# Full installation (all features)
~/projects/asl/asl.sh --install

# Install without GPU
~/projects/asl/asl.sh --install --skip gpu

# Install without Docker
~/projects/asl/asl.sh --install --skip docker

# Install with specific agent frameworks
~/projects/asl/asl.sh --install --with-agents

# Dry run (no changes made)
~/projects/asl/asl.sh --install --dry-run
```

### Usage Examples

```bash
# Check installation status
./asl.sh --status

# Manage llama.cpp service
./asl.sh --service enable
./asl.sh --service start
./asl.sh --service status
./asl.sh --service stop

# Secrets management
./asl.sh --secrets rotate
./asl.sh --secrets list
./asl.sh --secrets backup
./asl.sh --secrets restore

# Hardware optimization
./asl.sh --hardware detect
./asl.sh --hardware optimize
./asl.sh --hardware status

# Cleanup
./asl.sh --cleanup

# Uninstall
./asl.sh --uninstall
```

## 📚 Documentation

| Document | Description |
|----------|-------------|
| [INSTALL.md](docs/INSTALL.md) | Detailed installation instructions |
| [USAGE.md](docs/USAGE.md) | CLI usage and options reference |
| [CONFIG.md](docs/CONFIG.md) | Configuration options reference |
| [TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) | Common issues and solutions |

## 🛠️ Requirements

- **Linux Distribution**: Ubuntu 20.04+, Debian 10+, RHEL 8+, CentOS 8+, Arch, openSUSE
- **Shell**: Bash 4.2 or higher
- **Privileges**: Root or sudo access for system-wide installation
- **Disk Space**: Minimum 2GB available
- **Memory**: Minimum 2GB RAM recommended

## 📁 Directory Structure

```
asl/
├── asl.sh                 # Main entry script with CLI
├── LICENSE                # MIT License
├── .gitignore             # Git ignore rules
├── docs/                  # Documentation
│   ├── README.md
│   ├── INSTALL.md
│   ├── USAGE.md
│   ├── CONFIG.md
│   └── TROUBLESHOOTING.md
├── examples/              # Example configurations
├── setup/                 # Environment setup functions
│   └── setup_functions.sh
├── install/               # Package installation functions
│   └── install_functions.sh
├── docker/                # Docker configuration
│   └── docker_functions.sh
├── gpu/                   # GPU/CUDA setup
│   └── gpu_functions.sh
├── secrets/               # Secrets management
│   └── secrets_functions.sh
├── services/              # Systemd service management
│   └── service_functions.sh
├── agents/                # Agent framework installation
│   └── agent_functions.sh
├── cleanup/               # Cleanup utilities
│   └── cleanup_functions.sh
├── hooks/                 # Pre/post hooks
│   └── asl.sh
├── optimize/              # Hardware optimization
│   ├── optimize_functions.sh
│   ├── optimize_filesystem.sh
│   ├── optimize_kernel.sh
│   └── optimize_hardware_detect.sh
├── bin/                   # Executable scripts
└── tools_config/          # Tool configurations
```

## 🔧 Configuration

ASL uses a configuration file (`asl.conf`) for persistent settings. It's created on first run or can be created manually:

```bash
# Create default configuration
./asl.sh --install --dry-run  # Triggers config creation

# Edit configuration
nano ~/.config/asl/asl.conf
```

### Key Configuration Options

```bash
# Installation Options
INSTALL_GPU=true
INSTALL_DOCKER=true
INSTALL_OPT=false
INSTALL_TOOLS=true
INSTALL_MCP=false
INSTALL_AGENTS=false

# Python Environment
PYTHON_VERSION="3.11"
VIRTUAL_ENV_DIR="${HOME}/.local/share/asl/env"

# Llama.cpp Service
LLAMA_CPP_ENABLED=true
LLAMA_CPP_MODEL_PATH="${HOME}/.local/share/asl/models"
LLAMA_CPP_PORT=8080
LLAMA_CPP_WORKERS=2

# Secrets
SECRETS_DIR="${HOME}/.local/share/asl/secrets"
SECRETS_ENCRYPTION="age"
```

ASL follows the [XDG Base Directory Specification](https://specifications.freedesktop.org/basedir-spec/basedir-spec-latest.html); each location can be redirected by setting the corresponding `XDG_*` environment variable:

| Purpose                        | Default location              |
|--------------------------------|-------------------------------|
| Configuration (`asl.conf`)     | `~/.config/asl/`              |
| State, logs, backups           | `~/.local/state/asl/`         |
| Data (env, models, secrets)    | `~/.local/share/asl/`         |
| Cache                          | `~/.cache/asl/`               |

Data from the legacy `~/.asl` layout is migrated automatically when you run `--install` or the secrets commands.

## 🧪 Testing

Run the built-in tests:

```bash
# Run smoke tests
make test

# Run linting
make lint

# Run all checks
make check
```

## 🤝 Contributing

Contributions are welcome! Please read our [contributing guidelines](CONTRIBUTING.md) before submitting pull requests.

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📝 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- Inspired by the ODA repository structure
- Built with the open-source community in mind

## 📧 Support

For issues, feature requests, or questions:

- Open an [Issue](https://github.com/onisimchukv/asl/issues) on GitHub
- Check the [Troubleshooting Guide](docs/TROUBLESHOOTING.md)

## 📊 Version

**v1.0.0** - Initial release with core features and hardware optimization

---

**Made with ❤️ by Onisi**
