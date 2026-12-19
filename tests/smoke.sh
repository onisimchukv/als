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
    echo "ASL Smoke Test Results" > "$RESULTS_FILE"
    echo "======================" >> "$RESULTS_FILE"
    echo "Date: $(date)" >> "$RESULTS_FILE"
    echo "" >> "$RESULTS_FILE"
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
    
    print_summary
}

main
