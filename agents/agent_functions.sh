#!/bin/bash
# ASL - Agent Framework Installation Functions
# Handles installation of agent frameworks like AutoGen, LangChain, etc.

set -euo pipefail

# Source parent scripts
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/asl.sh"
source "${SCRIPT_DIR}/setup/setup_functions.sh"

# Agent framework configuration
AGENT_FRAMEWORKS=(
    "autogen"
    "langchain"
    "langchain-community"
    "langchainhub"
    "pyautogen"
    "crewai"
    "autogluon"
)

# Default versions
FRAMEWORK_VERSIONS=(
    "0.2.28"  # autogen
    "0.1.21"  # langchain
    "0.0.35"  # langchain-community
    "0.1.21"  # langchainhub
    "0.2.28"  # pyautogen
    "0.44.0"  # crewai
    "1.1.0"   # autogluon
)

# Initialize agent frameworks
init_agent_frameworks() {
    log_setup "INFO" "Initializing agent frameworks..."
    print_progress "Installing agent frameworks"
    
    # Check if pip is available
    if ! command -v pip3 &>/dev/null; then
        log_setup "ERROR" "pip3 not found, cannot install agent frameworks"
        return 1
    fi
    
    # Install frameworks
    for i in "${!AGENT_FRAMEWORKS[@]}"; do
        framework="${AGENT_FRAMEWORKS[$i]}"
        version="${FRAMEWORK_VERSIONS[$i]}"
        
        log_setup "INFO" "Installing $framework version $version..."
        
        # Install with version pinning
        pip3 install "==$version" "$framework" --quiet &>/dev/null || {
            # Try without version if specified version fails
            pip3 install "$framework" --quiet &>/dev/null || {
                log_setup "WARN" "Failed to install $framework"
                continue
            }
        }
        
        print_success "$framework installed"
    done
    
    print_success "Agent frameworks initialization complete"
}

# Install AutoGen
install_autogen() {
    log_setup "INFO" "Installing AutoGen..."
    print_progress "Installing AutoGen"
    
    if ! command -v pip3 &>/dev/null; then
        log_setup "ERROR" "pip3 not found"
        return 1
    fi
    
    pip3 install autogen --quiet &>/dev/null
    
    print_success "AutoGen installed successfully"
}

# Install LangChain
install_langchain() {
    log_setup "INFO" "Installing LangChain..."
    print_progress "Installing LangChain"
    
    if ! command -v pip3 &>/dev/null; then
        log_setup "ERROR" "pip3 not found"
        return 1
    fi
    
    pip3 install langchain langchain-community langchainhub --quiet &>/dev/null
    
    print_success "LangChain installed successfully"
}

# Install CrewAI
install_crewai() {
    log_setup "INFO" "Installing CrewAI..."
    print_progress "Installing CrewAI"
    
    if ! command -v pip3 &>/dev/null; then
        log_setup "ERROR" "pip3 not found"
        return 1
    fi
    
    pip3 install crewai --quiet &>/dev/null
    
    print_success "CrewAI installed successfully"
}

# Verify framework installation
verify_framework() {
    local framework="$1"
    local version="$2"
    
    log_setup "INFO" "Verifying $framework installation..."
    
    # Check if framework is installed
    if pip3 show "$framework" &>/dev/null; then
        # Get installed version
        local installed_version
        installed_version=$(pip3 show "$framework" 2>/dev/null | grep "Version" | cut -d' ' -f2)
        
        log_setup "INFO" "$framework is installed (version: $installed_version)"
        return 0
    else
        log_setup "ERROR" "$framework is not installed"
        return 1
    fi
}

# List installed frameworks
list_installed_frameworks() {
    log_setup "INFO" "Listing installed agent frameworks..."
    
    for framework in "${AGENT_FRAMEWORKS[@]}"; do
        if pip3 show "$framework" &>/dev/null; then
            local version
            version=$(pip3 show "$framework" 2>/dev/null | grep "Version" | cut -d' ' -f2)
            print_success "$framework: $version"
        else
            log_setup "WARN" "$framework: not installed"
        fi
    done
}

# Uninstall framework
uninstall_framework() {
    local framework="$1"
    
    log_setup "INFO" "Uninstalling $framework..."
    print_progress "Uninstalling $framework"
    
    if ! command -v pip3 &>/dev/null; then
        log_setup "ERROR" "pip3 not found"
        return 1
    fi
    
    pip3 uninstall -y "$framework" &>/dev/null
    
    print_success "$framework uninstalled"
}

# Main function to handle agent-related commands
asl_agent() {
    local command="${1:-}"
    shift || true
    
    case "$command" in
        init)
            init_agent_frameworks
            ;;
        autogen)
            install_autogen
            ;;
        langchain)
            install_langchain
            ;;
        crewai)
            install_crewai
            ;;
        verify)
            local framework="${2:-}"
            local version="${3:-}"
            if [[ -z "$framework" ]]; then
                log_setup "ERROR" "Framework name required"
                return 1
            fi
            verify_framework "$framework" "$version"
            ;;
        list)
            list_installed_frameworks
            ;;
        uninstall)
            local framework="${2:-}"
            if [[ -z "$framework" ]]; then
                log_setup "ERROR" "Framework name required"
                return 1
            fi
            uninstall_framework "$framework"
            ;;
        *)
            log_setup "ERROR" "Unknown agent command: $command"
            cat << 'EOF'
Available agent commands:
- init: Initialize all agent frameworks
- autogen: Install AutoGen
- langchain: Install LangChain
- crewai: Install CrewAI
- verify <framework>: Verify framework installation
- list: List installed frameworks
- uninstall <framework>: Uninstall a framework
EOF
            return 1
            ;;
    esac
}
