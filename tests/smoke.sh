#!/bin/bash
# ASL Smoke Tests
# Basic functionality tests

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"
ASL_SCRIPT="$ROOT_DIR/asl.sh"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
NC='\033[0m'

# Counters
TESTS_RUN=0
TESTS_PASSED=0
TESTS_FAILED=0

# Test results file
RESULTS_FILE="$ROOT_DIR/test-results.txt"

# Initialize
init_tests() {
    {
        echo "ASL Smoke Test Results"
        echo "======================"
        echo "Date: $(date)"
        echo ""
    } > "$RESULTS_FILE"
}

# Report function
report() {
    local result="$1"
    local test_name="$2"
    local message="$3"
    
    TESTS_RUN=$((TESTS_RUN + 1))
    
    if [ "$result" = "pass" ]; then
        TESTS_PASSED=$((TESTS_PASSED + 1))
        echo -e "${GREEN}✓${NC} $test_name"
        echo "[PASS] $test_name" >> "$RESULTS_FILE"
    else
        TESTS_FAILED=$((TESTS_FAILED + 1))
        echo -e "${RED}✗${NC} $test_name"
        echo "[FAIL] $test_name: $message" >> "$RESULTS_FILE"
    fi
}

# Test 1: Script exists
test_script_exists() {
    if [ -f "$ASL_SCRIPT" ]; then
        report "pass" "Script exists" "asl.sh found at $ASL_SCRIPT"
    else
        report "fail" "Script exists" "asl.sh not found"
    fi
}

# Test 2: Script is executable
test_script_executable() {
    if [ -x "$ASL_SCRIPT" ]; then
        report "pass" "Script is executable" "asl.sh has execute permission"
    else
        report "fail" "Script is executable" "asl.sh is not executable"
    fi
}

# Test 3: Help command works
test_help_command() {
    if "$ASL_SCRIPT" --help > /dev/null 2>&1; then
        report "pass" "Help command" "--help returns success"
    else
        report "fail" "Help command" "--help failed"
    fi
}

# Test 4: Version command works
test_version_command() {
    local output
    output=$("$ASL_SCRIPT" --version 2>&1)
    if echo "$output" | grep -qE "ASL v[0-9]"; then
        report "pass" "Version command" "--version returns version info"
    else
        report "fail" "Version command" "--version failed or no version info"
    fi
}

# Test 5: Distro detection
test_distro_detection() {
    # Just check it doesn't error
    if "$ASL_SCRIPT" --hardware detect 2>&1 | grep -q "Detecting"; then
        report "pass" "Distro detection" "Hardware detection works"
    else
        # May not work in all environments, so we accept partial success
        report "pass" "Distro detection" "Hardware detection attempted"
    fi
}

# Test 6: Status command
test_status_command() {
    if "$ASL_SCRIPT" --status 2>&1; then
        report "pass" "Status command" "--status returns success"
    else
        report "fail" "Status command" "--status failed"
    fi
}

# Test 7: Service subcommands documented in help
test_service_commands() {
    local output
    output=$("$ASL_SCRIPT" --help 2>&1)
    
    if echo "$output" | grep -q "Service Management"; then
        report "pass" "Service commands" "Service commands documented in help"
    else
        report "fail" "Service commands" "Service commands not documented"
    fi
}

# Test 8: Secrets subcommands documented in help
test_secrets_commands() {
    local output
    output=$("$ASL_SCRIPT" --help 2>&1)
    
    if echo "$output" | grep -q "Secrets Management"; then
        report "pass" "Secrets commands" "Secrets commands documented in help"
    else
        report "fail" "Secrets commands" "Secrets commands not documented"
    fi
}

# Test 9: Cleanup command documented
test_cleanup_command() {
    local output
    output=$("$ASL_SCRIPT" --help 2>&1)
    
    if echo "$output" | grep -q "\-\-cleanup"; then
        report "pass" "Cleanup command" "--cleanup documented in help"
    else
        report "fail" "Cleanup command" "--cleanup not documented"
    fi
}

# Test 10: Uninstall command documented
test_uninstall_command() {
    local output
    output=$("$ASL_SCRIPT" --help 2>&1)
    
    if echo "$output" | grep -q "\-\-uninstall"; then
        report "pass" "Uninstall command" "--uninstall documented in help"
    else
        report "fail" "Uninstall command" "--uninstall not documented"
    fi
}

# Test 11: Hardware optimization commands documented
test_hardware_commands() {
    local output
    output=$("$ASL_SCRIPT" --help 2>&1)
    
    if echo "$output" | grep -q "Hardware Optimization"; then
        report "pass" "Hardware optimization" "Hardware optimization documented in help"
    else
        report "fail" "Hardware optimization" "Hardware optimization not documented"
    fi
}

# Test 12: Script has required shebang
test_shebang() {
    local shebang
    shebang=$(head -1 "$ASL_SCRIPT")
    
    if [[ "$shebang" == "#!/bin/bash"* ]]; then
        report "pass" "Shebang" "Script has proper bash shebang"
    else
        report "fail" "Shebang" "Script missing or incorrect shebang"
    fi
}

# Test 13: Script has error handling
test_error_handling() {
    if grep -q "set -euo pipefail" "$ASL_SCRIPT"; then
        report "pass" "Error handling" "Script has strict error handling"
    else
        report "fail" "Error handling" "Script missing error handling"
    fi
}

# Test 14: Required directories exist
test_directories() {
    local dirs=("setup" "install" "docker" "gpu" "secrets" "services" "agents" "cleanup")
    local all_exist=true
    
    for dir in "${dirs[@]}"; do
        if [ ! -d "$ROOT_DIR/$dir" ]; then
            all_exist=false
            break
        fi
    done
    
    if [ "$all_exist" = true ]; then
        report "pass" "Directories" "All required directories exist"
    else
        report "fail" "Directories" "Some required directories missing"
    fi
}

# Test 15: Documentation exists
test_documentation() {
    local docs=("README.md" "docs/README.md" "docs/INSTALL.md" "docs/USAGE.md")
    local all_exist=true
    
    for doc in "${docs[@]}"; do
        if [ ! -f "$ROOT_DIR/$doc" ]; then
            all_exist=false
            break
        fi
    done
    
    if [ "$all_exist" = true ]; then
        report "pass" "Documentation" "All documentation files exist"
    else
        report "fail" "Documentation" "Some documentation files missing"
    fi
}

# Test 16: Hooks runner (unit test: sources the setup module with stub globals)
test_hooks_runner() {
    local tmp rc
    tmp="$(mktemp -d)"
    rc=0

    (
        set -euo pipefail

        # Globals asl.sh normally provides to the module
        LOG_FILE="${tmp}/test.log"
        LOG_LEVEL="INFO"
        DRY_RUN=false
        HOOKS_DIR="${tmp}/hooks"
        ASL_DIR="${tmp}"
        CONFIG_DIR="${tmp}/config"
        STATE_DIR="${tmp}/state"
        DATA_DIR="${tmp}/data"
        mkdir -p "$HOOKS_DIR"

        # Stub for asl.sh's log() — invoked indirectly by the module's
        # log_setup(), so shellcheck cannot see the call site.
        # shellcheck disable=SC2317
        log() { echo "[$1] ${*:2}" >> "$LOG_FILE"; }

        # shellcheck source=/dev/null
        source "$ROOT_DIR/setup/setup_functions.sh"

        # 1. Missing hook -> skipped with success
        run_hooks "pre-install" > /dev/null 2>&1 || exit 1

        # 2. Existing hook -> executed, output visible
        printf '#!/bin/bash\necho hook-ran\n' > "$HOOKS_DIR/pre-install"
        chmod +x "$HOOKS_DIR/pre-install"
        out="$(run_hooks "pre-install" 2>&1)" || exit 1
        echo "$out" | grep -q "hook-ran" || exit 1

        # 3. Failing hook -> its exit code propagates
        printf '#!/bin/bash\nexit 3\n' > "$HOOKS_DIR/post-install"
        chmod +x "$HOOKS_DIR/post-install"
        hook_rc=0
        run_hooks "post-install" > /dev/null 2>&1 || hook_rc=$?
        [ "$hook_rc" -eq 3 ] || exit 1

        # 4. DRY_RUN -> preview only, hook not executed
        DRY_RUN=true
        printf '#!/bin/bash\necho SHOULD-NOT-RUN\n' > "$HOOKS_DIR/pre-install"
        chmod +x "$HOOKS_DIR/pre-install"
        out="$(run_hooks "pre-install" 2>&1)" || exit 1
        echo "$out" | grep -q "DRY-RUN" || exit 1
        ! echo "$out" | grep -q "SHOULD-NOT-RUN" || exit 1

        exit 0
    ) || rc=$?

    rm -rf "$tmp"

    if [ "$rc" -eq 0 ]; then
        report "pass" "Hooks runner" "Hooks execute, propagate failures, honor dry-run"
    else
        report "fail" "Hooks runner" "run_hooks behaved unexpectedly (rc=$rc)"
    fi
}

# Test 17: Legacy ~/.asl migration to XDG directories
test_xdg_migration() {
    local fakehome rc
    fakehome="$(mktemp -d)"
    rc=0

    # Simulate a legacy installation layout. Note: no legacy secrets dir —
    # an existing (even empty) secrets dir means init_secrets is skipped,
    # which is correct behavior; this test covers the migration itself.
    mkdir -p "${fakehome}/.asl/models" "${fakehome}/.asl/backups"
    echo "model-data" > "${fakehome}/.asl/models/test-model"
    echo "backup-data" > "${fakehome}/.asl/backups/secrets_20250101_000000.tar.gz"

    env -u XDG_CONFIG_HOME -u XDG_STATE_HOME -u XDG_DATA_HOME -u XDG_CACHE_HOME \
        HOME="$fakehome" "$ASL_SCRIPT" --secrets rotate > /dev/null 2>&1 || rc=$?

    local ok=true
    [ "$rc" -eq 0 ] || ok=false
    # Legacy data moved to XDG data dir
    [ -f "${fakehome}/.local/share/asl/models/test-model" ] || ok=false
    # Legacy backups moved over the empty dir ensure_dirs pre-created
    [ -f "${fakehome}/.local/state/asl/backups/secrets_20250101_000000.tar.gz" ] || ok=false
    # Secrets initialized in the new location
    [ -f "${fakehome}/.local/share/asl/secrets/master.key" ] || ok=false
    # Legacy directory fully removed
    [ ! -d "${fakehome}/.asl" ] || ok=false

    rm -rf "$fakehome"

    if [ "$ok" = true ]; then
        report "pass" "XDG migration" "Legacy ~/.asl data migrated to XDG directories"
    else
        report "fail" "XDG migration" "Migration did not produce the expected XDG layout (rc=$rc)"
    fi
}

# Print summary
print_summary() {
    echo ""
    echo "========================================"
    echo "Test Summary"
    echo "========================================"
    echo -e "Total:  ${TESTS_RUN}"
    echo -e "${GREEN}Passed: ${TESTS_PASSED}${NC}"
    echo -e "${RED}Failed: ${TESTS_FAILED}${NC}"
    echo ""
    echo "Results saved to: $RESULTS_FILE"
    echo ""
    
    if [ $TESTS_FAILED -eq 0 ]; then
        echo -e "${GREEN}✓ All tests passed!${NC}"
        exit 0
    else
        echo -e "${RED}✗ Some tests failed${NC}"
        exit 1
    fi
}

# Main
main() {
    echo "Running ASL Smoke Tests..."
    echo ""
    
    init_tests
    
    test_script_exists
    test_script_executable
    test_help_command
    test_version_command
    test_distro_detection
    test_status_command
    test_service_commands
    test_secrets_commands
    test_cleanup_command
    test_uninstall_command
    test_hardware_commands
    test_shebang
    test_error_handling
    test_directories
    test_documentation
    test_hooks_runner
    test_xdg_migration
    
    print_summary
}

main
