#!/bin/bash

# CLI testing script for Claude Arena
# This script tests CLI integration and validates functionality

set -e

# Configuration
TEST_TIMEOUT="${TEST_TIMEOUT:-300}"
COVERAGE="${COVERAGE:-true}"
INTEGRATION="${INTEGRATION:-true}"
PERFORMANCE="${PERFORMANCE:-false}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging function
log() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')] $1${NC}"
}

warn() {
    echo -e "${YELLOW}[$(date +'%Y-%m-%d %H:%M:%S')] WARNING: $1${NC}"
}

error() {
    echo -e "${RED}[$(date +'%Y-%m-%d %H:%M:%S')] ERROR: $1${NC}"
    exit 1
}

info() {
    echo -e "${BLUE}[$(date +'%Y-%m-%d %H:%M:%S')] INFO: $1${NC}"
}

# Function to display usage
usage() {
    echo "Usage: $0 [options]"
    echo ""
    echo "Options:"
    echo "  --unit-only           Run only unit tests"
    echo "  --integration-only    Run only integration tests"
    echo "  --performance         Include performance tests"
    echo "  --no-coverage         Skip coverage collection"
    echo "  --timeout SECONDS     Test timeout (default: 300)"
    echo "  -h, --help            Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0"
    echo "  $0 --unit-only --no-coverage"
    echo "  $0 --performance --timeout 600"
}

# Function to check prerequisites
check_prerequisites() {
    log "Checking prerequisites..."

    # Check if Python is available
    if ! command -v python3 > /dev/null 2>&1; then
        error "Python3 is not available"
    fi

    # Check if pytest is available
    if ! python3 -c "import pytest" 2>/dev/null; then
        error "pytest is not installed. Install with: pip install pytest"
    fi

    # Check if required test packages are available
    local required_packages=("requests" "pytest-cov" "pytest-asyncio")
    for package in "${required_packages[@]}"; do
        if ! python3 -c "import ${package//-/_}" 2>/dev/null; then
            warn "Package '$package' not found. Installing..."
            pip3 install "$package" || error "Failed to install $package"
        fi
    done

    log "Prerequisites check completed"
}

# Function to run unit tests
run_unit_tests() {
    log "Running CLI unit tests..."

    local test_args=()

    if [ "$COVERAGE" = "true" ]; then
        test_args+=("--cov=src" "--cov-report=term-missing" "--cov-report=html")
    fi

    test_args+=(
        "tests/test_cli_unit.py"
        "-v"
        "--tb=short"
        "-x"
    )

    if timeout "$TEST_TIMEOUT" python3 -m pytest "${test_args[@]}"; then
        log "✓ CLI unit tests passed"
        return 0
    else
        error "✗ CLI unit tests failed"
        return 1
    fi
}

# Function to run integration tests
run_integration_tests() {
    if [ "$INTEGRATION" != "true" ]; then
        log "Skipping integration tests"
        return 0
    fi

    log "Running CLI integration tests..."

    local test_args=(
        "tests/test_cli_integration.py"
        "-v"
        "--tb=short"
        "-x"
        "--timeout=60"
    )

    if timeout "$TEST_TIMEOUT" python3 -m pytest "${test_args[@]}"; then
        log "✓ CLI integration tests passed"
        return 0
    else
        warn "⚠ CLI integration tests had failures"
        return 1
    fi
}

# Function to run performance tests
run_performance_tests() {
    if [ "$PERFORMANCE" != "true" ]; then
        log "Skipping performance tests"
        return 0
    fi

    log "Running CLI performance tests..."

    local test_args=(
        "tests/test_cli_performance.py"
        "-v"
        "--tb=short"
        "-x"
        "--benchmark-only"
    )

    if timeout "$TEST_TIMEOUT" python3 -m pytest "${test_args[@]}" 2>/dev/null; then
        log "✓ CLI performance tests passed"
        return 0
    else
        warn "⚠ CLI performance tests failed or not available"
        return 1
    fi
}

# Function to validate CLI commands
validate_cli_commands() {
    log "Validating CLI commands..."

    # Check if CLI entry points exist
    local cli_files=(
        "src/cli/__init__.py"
        "setup.py"
        "pyproject.toml"
    )

    for cli_file in "${cli_files[@]}"; do
        if [ -f "$cli_file" ]; then
            log "✓ Found CLI file: $cli_file"
        else
            warn "⚠ CLI file not found: $cli_file"
        fi
    done

    # Test command installation
    if python3 -c "import src.cli" 2>/dev/null; then
        log "✓ CLI module imports successfully"
    else
        warn "⚠ CLI module import failed"
    fi

    # Test basic CLI functionality if available
    if command -v claude-arena > /dev/null 2>&1; then
        if claude-arena --help > /dev/null 2>&1; then
            log "✓ CLI help command works"
        else
            warn "⚠ CLI help command failed"
        fi
    else
        info "CLI command not installed, skipping command tests"
    fi
}

# Function to validate configuration
validate_configuration() {
    log "Validating CLI configuration..."

    local config_files=(
        ".claude/config.json"
        "config/claude-arena.json"
        "claude-arena.config.js"
    )

    for config_file in "${config_files[@]}"; do
        if [ -f "$config_file" ]; then
            log "✓ Found configuration file: $config_file"

            # Validate JSON syntax
            if [[ "$config_file" == *.json ]]; then
                if python3 -m json.tool "$config_file" > /dev/null 2>&1; then
                    log "✓ Configuration file has valid JSON: $config_file"
                else
                    error "✗ Configuration file has invalid JSON: $config_file"
                fi
            fi
        else
            warn "⚠ Configuration file not found: $config_file"
        fi
    done
}

# Function to test MCP server integration
test_mcp_integration() {
    log "Testing MCP server integration..."

    local mcp_files=(
        "mcp-server/config.json"
        "mcp-server/production-config.json"
        "mcp-server/package.json"
    )

    for mcp_file in "${mcp_files[@]}"; do
        if [ -f "$mcp_file" ]; then
            log "✓ Found MCP file: $mcp_file"

            # Validate JSON syntax
            if [[ "$mcp_file" == *.json ]]; then
                if python3 -m json.tool "$mcp_file" > /dev/null 2>&1; then
                    log "✓ MCP file has valid JSON: $mcp_file"
                else
                    error "✗ MCP file has invalid JSON: $mcp_file"
                fi
            fi
        else
            warn "⚠ MCP file not found: $mcp_file"
        fi
    done
}

# Function to generate test report
generate_test_report() {
    log "Generating test report..."

    local report_file="cli-test-report-$(date +%Y%m%d_%H%M%S).txt"
    local total_tests=0
    local passed_tests=0
    local failed_tests=0

    # Count test results from pytest
    if [ -f ".coverage" ] && [ "$COVERAGE" = "true" ]; then
        log "Coverage report generated in htmlcov/"
    fi

    # Create report
    cat > "$report_file" << EOF
Claude Arena CLI Test Report
===========================
Date: $(date)
Test Duration: ${SECONDS}s
Coverage: $COVERAGE
Integration Tests: $INTEGRATION
Performance Tests: $PERFORMANCE

Test Results:
- Unit Tests: $(run_unit_tests > /dev/null 2>&1 && echo "PASSED" || echo "FAILED")
- Integration Tests: $(run_integration_tests > /dev/null 2>&1 && echo "PASSED" || echo "FAILED")
- Performance Tests: $(run_performance_tests > /dev/null 2>&1 && echo "PASSED" || echo "FAILED")
- Command Validation: $(validate_cli_commands > /dev/null 2>&1 && echo "PASSED" || echo "FAILED")
- Configuration Validation: $(validate_configuration > /dev/null 2>&1 && echo "PASSED" || echo "FAILED")
- MCP Integration: $(test_mcp_integration > /dev/null 2>&1 && echo "PASSED" || echo "FAILED")

Environment Information:
- Python Version: $(python3 --version)
- OS: $(uname -a)
- Shell: $SHELL

EOF

    log "Test report generated: $report_file"
}

# Function to cleanup after tests
cleanup() {
    log "Cleaning up test artifacts..."

    # Remove temporary test files
    find . -name "*.pyc" -delete 2>/dev/null || true
    find . -name "__pycache__" -type d -exec rm -rf {} + 2>/dev/null || true
    find . -name ".pytest_cache" -type d -exec rm -rf {} + 2>/dev/null || true

    # Keep coverage files if coverage is enabled
    if [ "$COVERAGE" != "true" ]; then
        rm -f .coverage 2>/dev/null || true
        rm -rf htmlcov 2>/dev/null || true
    fi

    log "Cleanup completed"
}

# Main test execution
main() {
    # Parse command line arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            --unit-only)
                INTEGRATION="false"
                shift
                ;;
            --integration-only)
                UNIT_TESTS="false"
                shift
                ;;
            --performance)
                PERFORMANCE="true"
                shift
                ;;
            --no-coverage)
                COVERAGE="false"
                shift
                ;;
            --timeout)
                TEST_TIMEOUT="$2"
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

    # Start timing
    SECONDS=0

    log "Starting Claude Arena CLI testing"
    info "Coverage: $COVERAGE"
    info "Integration: $INTEGRATION"
    info "Performance: $PERFORMANCE"
    info "Timeout: ${TEST_TIMEOUT}s"

    # Test workflow
    check_prerequisites
    validate_cli_commands
    validate_configuration
    test_mcp_integration

    # Run tests based on configuration
    local test_failed=false

    if [ "${UNIT_TESTS:-true}" = "true" ]; then
        if ! run_unit_tests; then
            test_failed=true
        fi
    fi

    if ! run_integration_tests; then
        test_failed=true
    fi

    if ! run_performance_tests; then
        test_failed=true
    fi

    generate_test_report
    cleanup

    if [ "$test_failed" = "false" ]; then
        log "All CLI tests completed successfully!"
        log "Test duration: ${SECONDS}s"
        exit 0
    else
        error "Some CLI tests failed"
    fi
}

# Handle script interruption
trap 'error "Test suite interrupted"' INT TERM

# Run main function
main "$@"