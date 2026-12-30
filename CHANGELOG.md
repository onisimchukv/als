# Changelog

All notable changes to ASL will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2024-10-21

### Added
- Initial release of ASL (Agentic Linux Setup)
- Multi-distribution support (Ubuntu, Debian, RHEL, CentOS, Arch, openSUSE)
- GPU/CUDA auto-detection and configuration
- Hardware optimization for AI/ML workloads
- Secrets management with encryption
- Agent framework installation (AutoGen, LangChain)
- Docker and container tools configuration
- Systemd service management for llama.cpp
- Cleanup utilities for unused resources
- Comprehensive logging system

### Improved
- Strict error handling with `set -euo pipefail`
- Configuration backup and resume capability
- Version compatibility checks
- Configuration validation

### Documentation
- README.md with quick start guide
- INSTALL.md with detailed installation instructions
- USAGE.md with CLI reference
- CONFIG.md with configuration options
- TROUBLESHOOTING.md with common issues
- CONTRIBUTING.md for contributors
- LICENSE (MIT)

### Security
- Encrypted secrets storage
- Configuration backup before changes
- Input validation
- Error handling for all operations

### Development
- ShellCheck linting support
- Syntax validation
- Smoke tests
- CI/CD pipeline (GitHub Actions)
- Makefile for development tasks

## [Unreleased]

### Added
- **XDG base directory support**: configuration, state, data, and cache now
  live under `${XDG_CONFIG_HOME:-~/.config}/asl`,
  `${XDG_STATE_HOME:-~/.local/state}/asl`,
  `${XDG_DATA_HOME:-~/.local/share}/asl`, and
  `${XDG_CACHE_HOME:-~/.cache}/asl` respectively. Any `XDG_*` variable in
  the environment is honored.
- **Legacy migration**: data in the old `~/.asl` layout (secrets, env,
  models, backups) is migrated automatically to the XDG directories when
  running `--install` or the secrets commands; `--dry-run` previews it.
- **Hooks runner**: the generated `pre-install`/`post-install` hook scripts
  (created by `init_hooks` in `hooks/`) are now actually executed during
  `--install`. Pre-install failure aborts the installation; post-install
  failure warns but does not roll back. Hook context (`ASL_DIR`,
  `CONFIG_DIR`, `STATE_DIR`, `DATA_DIR`, `LOG_FILE`) is exported to hook
  scripts, and `--dry-run` previews hook execution.
- **Smoke tests**: hooks-runner unit test and legacy-migration test
  (tests 16 and 17).

### Fixed
- **Pre-install hook template**: removed `pkill -f "asl.sh"`, which would
  have matched (and killed) the running installer itself, since the hook
  runs as a child of `asl.sh`.
- **Repository links**: docs referenced `github.com/onisimchukv/asl` while
  the repo was named `als`; the repository has been renamed to `asl`
  (old URLs redirect) and the `yourusername/asl` clone placeholder in
  `docs/INSTALL.md` now points to the real repository.
- **CLI dispatch**: `asl.sh` now actually routes commands to the module
  functions (`--install`, `--service`, `--secrets`, `--cleanup`, `--status`,
  `--uninstall`, `--hardware`). Previously every command was a no-op that
  only printed the banner.
- **Module sourcing**: modules no longer `source asl.sh` (which re-ran the
  whole script and caused recursive sourcing). `asl.sh` is now the single
  entry point and sources modules as pure function libraries.
- **`--dry-run`**: the flag is now honored in any position and prevents
  destructive operations (installation, hardware optimization, service
  changes, secrets rotation, uninstall) from touching the system.
- **Argument parsing**: single-pass parser; `--skip`, `--service`,
  `--secrets`, and `--hardware` validate their values and error out on
  unknown ones instead of silently ignoring them.
- **Secrets rotation**: two-phase rotation (decrypt all → regenerate key →
  re-encrypt all) replaces the previous one-by-one approach that corrupted
  remaining secrets mid-loop.
- **Cleanup**: package cleanup no longer calls a non-existent
  `detect_distro` command substitution; it uses the global `DISTRO` set by
  `asl.sh` (falls back to detection when empty).
- **Setup**: disk-space check no longer hard-requires `bc` (skips with a
  warning when absent).
- **Makefile**: removed the duplicate circular `check:` target; `lint` now
  fails on ShellCheck findings instead of swallowing them; `smoke` runs the
  real `tests/smoke.sh`.
- **CI**: lint job runs `shellcheck` directly (with the committed
  `.shellcheckrc`) instead of a reviewdog action that required external
  credentials; smoke job executes `tests/smoke.sh`.

### Changed
- Consolidated duplicate default-flag blocks in `asl.sh` into one
  authoritative set (config file can still override).
- `hooks/asl.sh` placeholder now has a shebang so it passes ShellCheck.
- State/log paths moved under `${HOME}/.local/state/asl` (created on
  demand); `--help` and `--version` work without root or a supported
  distro.
- **Paths unified under XDG** (see Added above): secrets, virtualenv, and
  models moved from `~/.asl/` to `~/.local/share/asl/`; secrets backups
  now land in the same backup directory as configuration backups
  (`${STATE_DIR}/backups`).
- **Uninstall**: removes the XDG data directory, backups, and any legacy
  `~/.asl`; configuration in `${CONFIG_DIR}` is kept (and reported) so
  user settings survive.
- **`--status`**: reports the XDG directories and flags legacy `~/.asl`
  data when present.

### Planned
- Interactive configuration wizard
- Rollback mechanism for failed installations
- Dry-run mode for all operations
- Progress tracking and estimates
- Timeout handling for network operations
- Caching for repeated installations
- Environment-specific configurations
- Configuration migration tools
- Enhanced logging with rotation
- Metrics collection
- Audit logging for security operations
- Python dependency management (requirements.txt)
- Test coverage improvement
- Integration tests
- Performance optimization
- Documentation improvements

---

## Version History

### 1.0.0 (October 2024)
- Initial public release
- Core features complete
- Basic testing implemented
- Documentation complete

---

## Notes

- This is the first public release
- All features are functional but may have bugs
- Please report issues on GitHub
- Active development continues
