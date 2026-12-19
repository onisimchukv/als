# Contributing to ASL

Thank you for your interest in contributing to ASL (Agentic Linux Setup)! This document guides you through the contribution process.

## 🎯 How to Contribute

### Reporting Bugs

Before creating a bug report, check:
- [Existing issues](https://github.com/onisimchukv/asl/issues)
- [Troubleshooting guide](docs/TROUBLESHOOTING.md)

**Good bug reports:**
- Explain the problem clearly
- Include steps to reproduce
- Include expected vs actual behavior
- Include environment details (OS, bash version, etc.)

### Suggesting Features

Feature suggestions help improve ASL for everyone. Please include:
- Use case scenario
- Proposed implementation
- Alternative solutions considered

### Pull Requests

1. **Fork** the repository
2. **Create a branch** from `main`:
   ```bash
   git checkout -b feature/amazing-feature
   ```
3. **Make your changes**
4. **Test thoroughly**
5. **Add tests** if applicable
6. **Update documentation** if needed
7. **Commit** with clear messages
8. **Push** to your fork
9. **Open a Pull Request**

## 📋 Development Guidelines

### Code Style

- Use `set -euo pipefail` at the top of all scripts
- Follow [ShellCheck](https://www.shellcheck.net/) best practices
- Use consistent naming conventions:
  - Variables: `UPPER_SNAKE_CASE`
  - Functions: `snake_case`
- Add comments for complex logic
- Keep functions focused and single-purpose

### Testing Requirements

All pull requests must:
- Pass existing tests
- Include tests for new functionality
- Pass ShellCheck linting
- Have no syntax errors

### Documentation

- Update [README.md](README.md) for user-facing changes
- Update relevant doc files in `docs/`
- Add examples where applicable
- Update changelog if needed

## 🧪 Testing

### Run Tests

```bash
# Smoke tests
./tests/smoke.sh

# Lint all scripts
shellcheck $(find . -name "*.sh")

# Syntax check
bash -n asl.sh
bash -n setup/setup_functions.sh
# ... etc for all scripts
```

### Test Scenarios

- ✅ Distro detection (Ubuntu, Debian, RHEL, Arch, etc.)
- ✅ Help command works
- ✅ Version command works
- ✅ All subcommands recognized
- ✅ Error handling works correctly
- ✅ Logging functions work

## 📁 File Structure Guidelines

### New Modules

When adding new functionality:

1. Create module directory (e.g., `modules/new-feature/`)
2. Create function file (e.g., `new_feature_functions.sh`)
3. Add to main script's case statement
4. Update documentation
5. Add tests

### Example

```bash
# In asl.sh
case "${1:-}" in
    # ... existing commands
    new-feature)
        source "${SCRIPT_DIR}/modules/new-feature/new_feature.sh"
        new_feature_subcommand "$@"
        ;;
esac
```

## 🔒 Security Considerations

When contributing:

- **Never commit secrets or credentials**
- **Review security implications** of new features
- **Add appropriate error handling**
- **Validate all inputs**
- **Follow principle of least privilege**

## 📖 Resources

- [ShellCheck Documentation](https://www.shellcheck.net/docs/)
- [Bash Programming Guide](https://tldp.org/LDP/abs/html/)
- [Shell Script Best Practices](https://google.github.io/styleguide/shellguide.html)

## 🤝 Code of Conduct

Please be respectful and inclusive in all interactions. We aim to create a welcoming environment for contributors from all backgrounds.

## 📮 Contact

- **Issues**: [GitHub Issues](https://github.com/onisimchukv/asl/issues)
- **Discussions**: [GitHub Discussions](https://github.com/onisimchukv/asl/discussions)

---

**Thank you for contributing to ASL!** 🎉
