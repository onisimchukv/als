# Development Guide

This guide covers development practices for contributing to ASL.

## 🚀 Getting Started

### Prerequisites

- Bash 4.2 or higher
- Git
- ShellCheck (for linting)

### Setup Development Environment

```bash
# Clone the repository
git clone https://github.com/onisimchukv/asl.git
cd asl

# Install development tools
make dev-install

# Run tests to ensure everything works
make test
```

## 📝 Code Style Guidelines

### Shell Script Best Practices

1. **Always use strict mode**
   ```bash
   set -euo pipefail
   ```

2. **Use consistent variable naming**
   ```bash
   # Good
   INSTALL_GPU=true
   DISTRO_NAME="ubuntu"
   
   # Bad
   install_gpu = true
   distro = "ubuntu"
   ```

3. **Add comments for complex logic**
   ```bash
   # Check if Docker is installed before configuring
   if command -v docker &>/dev/null; then
       echo "Docker is already installed"
   fi
   ```

4. **Use functions for reusable code**
   ```bash
   # Good
   validate_distro() {
       # validation logic
   }
   
   validate_distro
   ```

5. **Handle errors gracefully**
   ```bash
   install_package() {
       if ! apt-get install -y "$PACKAGE"; then
           log "ERROR" "Failed to install $PACKAGE"
           return 1
       fi
   }
   ```

### Logging Convention

```bash
log() {
    local level="$1"
    shift
    local message="$*"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    case "$level" in
        DEBUG)   log "DEBUG" "[ASL] ${timestamp} ${message}" ;;
        INFO)    log "INFO" "[ASL] ${timestamp} ${message}" ;;
        WARN)    log "WARN" "[ASL] ${timestamp} ${message}" ;;
        ERROR)   log "ERROR" "[ASL] ${timestamp} ${message}" ;;
    esac
}
```

## 🧪 Testing

### Running Tests

```bash
# Run all tests
make test

# Run specific test suites
make lint      # ShellCheck linting
make check     # Syntax validation
make smoke     # Smoke tests
make docs      # Documentation validation
```

### Writing Tests

Tests should be in `tests/` directory:

```bash
tests/
├── smoke.sh          # Basic functionality tests
├── unit/             # Unit tests
│   ├── test_distro_detection.sh
│   ├── test_package_install.sh
│   └── ...
└── integration/      # Integration tests
    ├── test_full_install.sh
    └── ...
```

### Test Requirements

- Tests must be idempotent (safe to run multiple times)
- Tests should not require root privileges when possible
- Tests should provide clear error messages
- Tests should be isolated (no side effects)

## 📦 Adding New Features

### 1. Create Module Directory

```bash
mkdir -p modules/new-feature
```

### 2. Create Function File

```bash
# modules/new-feature/new_feature_functions.sh
#!/bin/bash
set -euo pipefail

new_feature_install() {
    log "INFO" "Installing new feature..."
    # installation logic
}

new_feature_uninstall() {
    log "INFO" "Uninstalling new feature..."
    # uninstallation logic
}
```

### 3. Add to Main Script

Update `asl.sh` case statement:

```bash
case "${1:-}" in
    # ... existing commands
    new-feature)
        source "${SCRIPT_DIR}/modules/new-feature/new_feature_functions.sh"
        new_feature_subcommand "$@"
        ;;
esac
```

### 4. Update Documentation

- Update README.md
- Add to docs/USAGE.md
- Add examples if applicable

### 5. Add Tests

```bash
# tests/unit/test_new_feature.sh
test_new_feature_install() {
    # test logic
}
```

## 🔧 Development Workflow

### Branch Naming

```
feature/feature-name
bugfix/issue-number-description
docs/documentation-update
test/test-addition
```

### Commit Messages

Use conventional commits:

```
feat: Add new GPU detection feature
fix: Resolve issue with Docker installation on Fedora
docs: Update README with new installation options
test: Add tests for secrets management
refactor: Improve error handling in install_functions
```

### Pull Request Template

1. Describe the change
2. Link to related issues
3. Include testing steps
4. Mention breaking changes (if any)
5. Update documentation status

## 🌐 CI/CD

### GitHub Actions

Tests run automatically on:
- Push to `main` or `develop`
- Pull requests to `main`

### Required Checks

- ShellCheck linting
- Bash syntax validation
- Smoke tests
- Documentation validation

## 📚 Resources

- [ShellCheck Documentation](https://www.shellcheck.net/docs/)
- [Bash Programming Guide](https://tldp.org/LDP/abs/html/)
- [Shell Script Best Practices](https://google.github.io/styleguide/shellguide.html)
- [EditorConfig](https://editorconfig.org/)

## 🐛 Debugging

### Enable Debug Mode

```bash
# Add to script temporarily
set -x

# Or run with
bash -x asl.sh --install
```

### Logging

```bash
# Set log level
export ASL_LOG_LEVEL=DEBUG

# View logs
tail -f asl/asl.log
```

## 📊 Performance

### Optimization Tips

1. **Avoid repeated command lookups**
   ```bash
   # Bad
   command -v docker && docker run ...
   command -v docker && docker run ...
   
   # Good
   DOCKER_CMD=$(command -v docker)
   $DOCKER_CMD run ...
   $DOCKER_CMD run ...
   ```

2. **Use arrays for lists**
   ```bash
   packages=(curl wget git jq)
   for pkg in "${packages[@]}"; do
       install_package "$pkg"
   done
   ```

3. **Cache results when appropriate**
   ```bash
   DISTRO=$(detect_distro)
   # Use DISTRO instead of calling detect_distro again
   ```

## 🔒 Security

### Security Checklist

- [ ] No hardcoded secrets or credentials
- [ ] Validate all user inputs
- [ ] Use least privilege principle
- [ ] Sanitize file paths
- [ ] Handle errors gracefully
- [ ] Log security-relevant events
- [ ] Follow principle of defense in depth

### Common Vulnerabilities to Avoid

- Command injection (always quote variables)
- Path traversal (validate paths)
- Information disclosure (don't log sensitive data)
- Privilege escalation (check permissions)

## 📞 Support

- **Issues**: [GitHub Issues](https://github.com/onisimchukv/asl/issues)
- **Discussions**: [GitHub Discussions](https://github.com/onisimchukv/asl/discussions)
- **Documentation**: See [docs/](docs/) directory

---

**Happy coding!** 🎉
