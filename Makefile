# ASL Makefile
# Development and testing utilities

SHELL := /bin/bash
SHELLCHECK_FILES := \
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
	shared/common_functions.sh \
	hooks/asl.sh \
	tests/smoke.sh

.PHONY: all test lint syntax smoke docs clean help

# Default target
all: test

# Help target
help:
	@echo "ASL Development Targets"
	@echo ""
	@echo "Available targets:"
	@echo "  make test      - Run all checks (lint, syntax, smoke)"
	@echo "  make lint      - Run ShellCheck on all scripts"
	@echo "  make syntax    - Run bash syntax checks on all scripts"
	@echo "  make smoke     - Run smoke tests"
	@echo "  make docs      - Validate documentation"
	@echo "  make clean     - Clean generated files"
	@echo "  make help      - Show this help message"

# Run all tests
test: lint syntax smoke

# Run ShellCheck on all scripts (fails on any finding)
lint:
	@echo "Running ShellCheck..."
	@shellcheck $(SHELLCHECK_FILES)
	@echo "✓ All ShellCheck checks passed"

# Check bash syntax on all scripts
syntax:
	@echo "Checking bash syntax..."
	@for script in $$(find . -name "*.sh" -type f -not -path "./.git/*"); do \
		echo "  Checking $$script..."; \
		bash -n "$$script" || { echo "Syntax error in $$script" && exit 1; }; \
	done
	@echo "✓ All syntax checks passed"

# Run smoke tests
smoke:
	@echo "Running smoke tests..."
	@./tests/smoke.sh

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