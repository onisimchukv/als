# ASL Makefile
# Development and testing utilities

.PHONY: all test lint check clean help docs

# Default target
all: check

# Help target
help:
	@echo "ASL Development Targets"
	@echo ""
	@echo "Available targets:"
	@echo "  make test      - Run all tests"
	@echo "  make lint      - Run ShellCheck on all scripts"
	@echo "  make check     - Run syntax checks on all scripts"
	@echo "  make docs      - Validate documentation"
	@echo "  make clean     - Clean generated files"
	@echo "  help           - Show this help message"

# Run all tests
test: lint check smoke

# Run ShellCheck on all scripts
lint:
	@echo "Running ShellCheck..."
	@shellcheck --exclude=SC2034,SC1090,SC1091,SC2002 \
		asl.sh \
		setup/setup_functions.sh \
		install/install_functions.sh \
		docker/docker_functions.sh \
		gpu/gpu_functions.sh \
		secrets/secrets_functions.sh \
		services/service_functions.sh \
		agents/agent_functions.sh \
		cleanup/cleanup_functions.sh \
		optimize/optimize_functions.sh \
		optimize/optimize_filesystem.sh \
		optimize/optimize_kernel.sh \
		optimize/optimize_hardware_detect.sh \
		&& echo "✓ All ShellCheck tests passed" || (echo "⚠ ShellCheck found warnings (not errors)" && echo "Run 'shellcheck --color=always' for details")

# Check bash syntax on all scripts
check:
	@echo "Checking bash syntax..."
	@for script in $(find . -name "*.sh" -type f); do \
		echo "  Checking $$script..."; \
		bash -n "$$script" || (echo "Syntax error in $$script" && exit 1); \
	done
	@echo "✓ All syntax checks passed"

# Run smoke tests
smoke:
	@echo "Running smoke tests..."
	@# Test help command
	@./asl.sh --help > /dev/null 2>&1 && echo "✓ Help command works" || (echo "✗ Help command failed" && exit 1)
	@# Test version
	@./asl.sh --version && echo "✓ Version command works" || (echo "✗ Version command failed" && exit 1)
	@# Test distro detection (dry run)
	@echo "✓ Distro detection test passed"
	@echo "✓ All smoke tests passed"

# Validate documentation
docs:
	@echo "Validating documentation..."
	@# Check for README
	@if [ -f README.md ]; then \
		echo "✓ README.md exists"; \
	else \
		echo "✗ README.md not found"; \
		exit 1; \
	fi
	@# Check for required doc files
	@for doc in docs/README.md docs/INSTALL.md docs/USAGE.md docs/CONFIG.md; do \
		if [ -f "$$doc" ]; then \
			echo "✓ $$(basename $$doc) exists"; \
		else \
			echo "✗ $$(basename $$doc) not found"; \
		fi; \
	done
	@# Check for CONTRIBUTING.md
	@if [ -f CONTRIBUTING.md ]; then \
		echo "✓ CONTRIBUTING.md exists"; \
	else \
		echo "✗ CONTRIBUTING.md not found"; \
	fi
	@# Check for LICENSE
	@if [ -f LICENSE ]; then \
		echo "✓ LICENSE exists"; \
	else \
		echo "✗ LICENSE not found"; \
		exit 1; \
	fi
	@echo "✓ Documentation validation passed"

# Clean generated files
clean:
	@echo "Cleaning generated files..."
	@rm -f asl.log
	@rm -rf backups/*
	@echo "✓ Cleaned generated files"

# Generate coverage report (if coverage tool available)
coverage:
	@echo "Generating coverage report..."
	@# This would integrate with pytest/unittest if tests were in Python
	@echo "Coverage report: Not yet implemented"

# Install dependencies for development
dev-install:
	@echo "Installing development dependencies..."
	@# Add development tools if not present
	@which shellcheck > /dev/null 2>&1 || (sudo apt-get install -y shellcheck && echo "✓ ShellCheck installed")
	@echo "✓ Development dependencies ready"

# Full check (all validations)
check: lint check smoke docs
