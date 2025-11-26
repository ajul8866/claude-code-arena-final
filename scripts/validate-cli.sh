#!/bin/bash

# CLI validation script for Claude Arena
# This script validates CLI configuration and installation

set -e

# Configuration
STRICT="${STRICT:-false}"
VERBOSE="${VERBOSE:-false}"
CONFIG_FILES=".claude/config.json config/claude-arena.json"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Counters for validation results
TOTAL_CHECKS=0
PASSED_CHECKS=0
FAILED_CHECKS=0

# Logging function
log() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')] $1${NC}"
}

warn() {
    echo -e "${YELLOW}[$(date +'%Y-%m-%d %H:%M:%S')] WARNING: $1${NC}"
}

error() {
    echo -e "${RED}[$(date +'%Y-%m-%d %H:%M:%S')] ERROR: $1${NC}"
    ((FAILED_CHECKS++))
}

info() {
    echo -e "${BLUE}[$(date +'%Y-%m-%d %H:%M:%S')] INFO: $1${NC}"
}

# Function to increment counters
increment_checks() {
    ((TOTAL_CHECKS++))
    if [ "$1" = "pass" ]; then
        ((PASSED_CHECKS++))
    fi
}

# Function to display usage
usage() {
    echo "Usage: $0 [options]"
    echo ""
    echo "Options:"
    echo "  --strict            Fail on any validation error"
    echo "  --verbose           Show detailed validation output"
    echo "  --config-file FILE  Validate specific configuration file"
    echo "  -h, --help          Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0"
    echo "  $0 --strict --verbose"
    echo "  $0 --config-file .claude/config.json"
}

# Function to validate JSON file
validate_json_file() {
    local file="$1"
    increment_checks "pending"

    if [ ! -f "$file" ]; then
        error "Configuration file not found: $file"
        return 1
    fi

    if python3 -m json.tool "$file" > /dev/null 2>&1; then
        log "✓ JSON syntax valid: $file"
        increment_checks "pass"
        return 0
    else
        error "✗ Invalid JSON syntax: $file"
        if [ "$VERBOSE" = "true" ]; then
            python3 -m json.tool "$file" 2>&1 | head -5
        fi
        return 1
    fi
}

# Function to validate configuration schema
validate_config_schema() {
    local file="$1"
    increment_checks "pending"

    # Check for required top-level fields
    local required_fields=("claude" "name" "version")
    local missing_fields=()

    for field in "${required_fields[@]}"; do
        if ! python3 -c "import json; data=json.load(open('$file')); assert '$field' in data" 2>/dev/null; then
            missing_fields+=("$field")
        fi
    done

    if [ ${#missing_fields[@]} -eq 0 ]; then
        log "✓ Required fields present in: $file"
        increment_checks "pass"
        return 0
    else
        error "✗ Missing required fields in $file: ${missing_fields[*]}"
        return 1
    fi
}

# Function to validate CLI commands structure
validate_cli_commands() {
    local file="$1"
    increment_checks "pending"

    # Check if commands are properly structured
    if python3 -c "
import json
data = json.load(open('$file'))
if 'claude' in data and 'commands' in data['claude']:
    commands = data['claude']['commands']
    assert isinstance(commands, dict)
    for cmd, config in commands.items():
        assert 'description' in config
        if 'parameters' in config:
            assert isinstance(config['parameters'], dict)
    print('CLI commands structure valid')
else:
    raise Exception('No commands section found')
" 2>/dev/null; then
        log "✓ CLI commands structure valid in: $file"
        increment_checks "pass"
        return 0
    else
        error "✗ Invalid CLI commands structure in: $file"
        return 1
    fi
}

# Function to validate MCP configuration
validate_mcp_config() {
    increment_checks "pending"

    local mcp_files=(
        "mcp-server/config.json"
        "mcp-server/production-config.json"
    )

    local mcp_valid=true
    for mcp_file in "${mcp_files[@]}"; do
        if [ -f "$mcp_file" ]; then
            if validate_json_file "$mcp_file"; then
                log "✓ MCP configuration valid: $mcp_file"
            else
                mcp_valid=false
            fi
        fi
    done

    if [ "$mcp_valid" = "true" ]; then
        increment_checks "pass"
        return 0
    else
        error "✗ MCP configuration validation failed"
        return 1
    fi
}

# Function to validate plugin configuration
validate_plugin_config() {
    local file="$1"
    increment_checks "pending"

    # Check plugin-specific fields
    if python3 -c "
import json
data = json.load(open('$file'))
if 'claude' in data and 'plugin' in data['claude']:
    plugin = data['claude']['plugin']
    assert 'type' in plugin
    assert 'capabilities' in plugin
    assert isinstance(plugin['capabilities'], list)
    assert 'permissions' in plugin
    assert isinstance(plugin['permissions'], list)
    print('Plugin configuration valid')
else:
    raise Exception('No plugin section found')
" 2>/dev/null; then
        log "✓ Plugin configuration valid in: $file"
        increment_checks "pass"
        return 0
    else
        error "✗ Invalid plugin configuration in: $file"
        return 1
    fi
}

# Function to validate security configuration
validate_security_config() {
    local file="$1"
    increment_checks "pending"

    if python3 -c "
import json
data = json.load(open('$file'))
if 'claude' in data and 'security' in data['claude']:
    security = data['claude']['security']
    assert 'authentication' in security
    assert 'rate-limit' in security
    print('Security configuration valid')
else:
    print('No security section found (optional)')
" 2>/dev/null; then
        log "✓ Security configuration valid in: $file"
        increment_checks "pass"
        return 0
    else
        error "✗ Invalid security configuration in: $file"
        return 1
    fi
}

# Function to validate integration configuration
validate_integration_config() {
    local file="$1"
    increment_checks "pending"

    if python3 -c "
import json
data = json.load(open('$file'))
if 'claude' in data and 'integration' in data['claude']:
    integration = data['claude']['integration']
    if 'mcp' in integration:
        assert 'enabled' in integration['mcp']
    if 'github' in integration:
        assert 'enabled' in integration['github']
    print('Integration configuration valid')
else:
    print('No integration section found (optional)')
" 2>/dev/null; then
        log "✓ Integration configuration valid in: $file"
        increment_checks "pass"
        return 0
    else
        error "✗ Invalid integration configuration in: $file"
        return 1
    fi
}

# Function to validate CLI entry points
validate_cli_entry_points() {
    increment_checks "pending"

    # Check for CLI entry points
    local entry_points=(
        "src/cli/__init__.py"
        "setup.py"
        "pyproject.toml"
    )

    local found_entry_points=0
    for entry_point in "${entry_points[@]}"; do
        if [ -f "$entry_point" ]; then
            ((found_entry_points++))
            if [ "$VERBOSE" = "true" ]; then
                log "✓ Found entry point: $entry_point"
            fi
        fi
    done

    if [ $found_entry_points -gt 0 ]; then
        log "✓ CLI entry points found ($found_entry_points)"
        increment_checks "pass"
        return 0
    else
        error "✗ No CLI entry points found"
        return 1
    fi
}

# Function to validate dependencies
validate_dependencies() {
    increment_checks "pending"

    # Check if required CLI dependencies are available
    local dependencies=("click" "pydantic" "requests" "pyyaml")
    local missing_deps=()

    for dep in "${dependencies[@]}"; do
        if ! python3 -c "import $dep" 2>/dev/null; then
            missing_deps+=("$dep")
        fi
    done

    if [ ${#missing_deps[@]} -eq 0 ]; then
        log "✓ All CLI dependencies available"
        increment_checks "pass"
        return 0
    else
        error "✗ Missing dependencies: ${missing_deps[*]}"
        return 1
    fi
}

# Function to validate file permissions
validate_file_permissions() {
    increment_checks "pending"

    # Check if scripts are executable
    local scripts=(
        "scripts/deploy.sh"
        "scripts/backup.sh"
        "scripts/restore.sh"
        "scripts/test-cli.sh"
    )

    local permission_issues=0
    for script in "${scripts[@]}"; do
        if [ -f "$script" ]; then
            if [ -x "$script" ]; then
                if [ "$VERBOSE" = "true" ]; then
                    log "✓ Script executable: $script"
                fi
            else
                warn "⚠ Script not executable: $script"
                ((permission_issues++))
            fi
        fi
    done

    if [ $permission_issues -eq 0 ]; then
        log "✓ File permissions are correct"
        increment_checks "pass"
        return 0
    else
        warn "⚠ Some file permission issues found ($permission_issues files)"
        # Don't fail in non-strict mode
        if [ "$STRICT" = "true" ]; then
            return 1
        else
            increment_checks "pass"
            return 0
        fi
    fi
}

# Function to validate environment variables
validate_environment_variables() {
    increment_checks "pending"

    # Check for recommended environment variables
    local env_vars=(
        "CLAUDE_ARENA_API_KEY"
        "CLAUDE_ARENA_ENDPOINT"
        "DATABASE_URL"
        "REDIS_URL"
    )

    local missing_vars=0
    for var in "${env_vars[@]}"; do
        if [ -z "${!var}" ]; then
            ((missing_vars++))
            if [ "$VERBOSE" = "true" ]; then
                warn "⚠ Environment variable not set: $var"
            fi
        fi
    done

    if [ $missing_vars -eq 0 ]; then
        log "✓ All environment variables set"
        increment_checks "pass"
        return 0
    else
        warn "⚠ Some environment variables not set ($missing_vars)"
        # Don't fail in non-strict mode
        if [ "$STRICT" = "true" ]; then
            return 1
        else
            increment_checks "pass"
            return 0
        fi
    fi
}

# Function to validate test configuration
validate_test_configuration() {
    increment_checks "pending"

    # Check if test files exist and are properly structured
    local test_files=(
        "tests/test_cli_integration.py"
        "tests/test_cli_unit.py"
        "scripts/test-cli.sh"
    )

    local valid_tests=0
    for test_file in "${test_files[@]}"; do
        if [ -f "$test_file" ]; then
            ((valid_tests++))
            if [ "$VERBOSE" = "true" ]; then
                log "✓ Found test file: $test_file"
            fi
        fi
    done

    if [ $valid_tests -gt 0 ]; then
        log "✓ Test configuration valid ($valid_tests test files found)"
        increment_checks "pass"
        return 0
    else
        warn "⚠ No test files found"
        # Don't fail in non-strict mode
        if [ "$STRICT" = "true" ]; then
            return 1
        else
            increment_checks "pass"
            return 0
        fi
    fi
}

# Function to generate validation report
generate_validation_report() {
    log ""
    log "=== CLI Validation Report ==="
    log "Total checks: $TOTAL_CHECKS"
    log "Passed: $PASSED_CHECKS"
    log "Failed: $FAILED_CHECKS"
    log "Success rate: $(( PASSED_CHECKS * 100 / TOTAL_CHECKS ))%"
    log ""

    if [ $FAILED_CHECKS -eq 0 ]; then
        log "🎉 All validations passed!"
        return 0
    else
        log "❌ $FAILED_CHECKS validation(s) failed"
        return 1
    fi
}

# Main validation function
main() {
    # Parse command line arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            --strict)
                STRICT="true"
                shift
                ;;
            --verbose)
                VERBOSE="true"
                shift
                ;;
            --config-file)
                CONFIG_FILES="$2"
                shift 2
                ;;
            -h|--help)
                usage
                exit 0
                ;;
            *)
                error "Unknown option: $1. Use -h for help."
                ;;
        esac
    done

    log "Starting Claude Arena CLI validation"
    info "Strict mode: $STRICT"
    info "Verbose mode: $VERBOSE"
    info "Config files: $CONFIG_FILES"

    # Run validations
    for config_file in $CONFIG_FILES; do
        if [ -f "$config_file" ]; then
            log "Validating configuration file: $config_file"
            validate_json_file "$config_file"
            validate_config_schema "$config_file"
            validate_cli_commands "$config_file"
            validate_plugin_config "$config_file"
            validate_security_config "$config_file"
            validate_integration_config "$config_file"
        else
            error "Configuration file not found: $config_file"
        fi
    done

    # Additional validations
    validate_mcp_config
    validate_cli_entry_points
    validate_dependencies
    validate_file_permissions
    validate_environment_variables
    validate_test_configuration

    # Generate report
    if generate_validation_report; then
        exit 0
    else
        if [ "$STRICT" = "true" ]; then
            exit 1
        else
            warn "Validation completed with errors (non-strict mode)"
            exit 0
        fi
    fi
}

# Handle script interruption
trap 'error "Validation interrupted"' INT TERM

# Run main function
main "$@"