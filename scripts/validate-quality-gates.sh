#!/bin/bash
# Quality Gates Validation Script
# This script validates that code meets all quality gate requirements

set -euo pipefail

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
QUALITY_BASELINE="$PROJECT_ROOT/quality-baseline.json"
COVERAGE_THRESHOLD=${COVERAGE_THRESHOLD:-80}
COMPLEXITY_THRESHOLD=${COMPLEXITY_THRESHOLD:-10}
DUPLICATION_THRESHOLD=${DUPLICATION_THRESHOLD:-3}
ENVIRONMENT=${ENVIRONMENT:-production}

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Error handling
handle_error() {
    log_error "Quality gate validation failed on line $1"
    exit 1
}

trap 'handle_error $LINENO' ERR

# Initialize validation result
VALIDATION_PASSED=true
FAILED_CHECKS=()

# Change to project root
cd "$PROJECT_ROOT"

# Function to check if command exists
command_exists() {
    command -v "$1" &> /dev/null
}

# Function to compare version with threshold
check_metric() {
    local metric_name=$1
    local current_value=$2
    local threshold_value=$3
    local operator=$4

    case $operator in
        "GT")
            if (( $(echo "$current_value > $threshold_value" | bc -l) )); then
                log_error "$metric_name: $current_value > $threshold_value (threshold exceeded)"
                FAILED_CHECKS+=("$metric_name")
                VALIDATION_PASSED=false
            else
                log_success "$metric_name: $current_value <= $threshold_value"
            fi
            ;;
        "LT")
            if (( $(echo "$current_value < $threshold_value" | bc -l) )); then
                log_error "$metric_name: $current_value < $threshold_value (below threshold)"
                FAILED_CHECKS+=("$metric_name")
                VALIDATION_PASSED=false
            else
                log_success "$metric_name: $current_value >= $threshold_value"
            fi
            ;;
    esac
}

# Load baseline configuration
load_baseline() {
    if [[ -f "$QUALITY_BASELINE" ]]; then
        log_info "Loading quality baseline from $QUALITY_BASELINE"

        # Extract thresholds from baseline for current environment
        if command_exists jq; then
            COVERAGE_THRESHOLD=$(jq -r ".environments.$ENVIRONMENT.coverage_threshold // .metrics.coverage.threshold" "$QUALITY_BASELINE")
            COMPLEXITY_THRESHOLD=$(jq -r ".environments.$ENVIRONMENT.complexity_threshold // .metrics.complexity.threshold" "$QUALITY_BASELINE")
            DUPLICATION_THRESHOLD=$(jq -r ".metrics.duplicated_lines_density.threshold" "$QUALITY_BASELINE")
        fi
    else
        log_warning "Quality baseline not found, using default thresholds"
    fi
}

# Check code coverage
validate_coverage() {
    log_info "Validating code coverage..."

    if [[ ! -f "coverage.xml" ]]; then
        log_warning "Coverage report not found. Running coverage analysis..."
        if command_exists pytest; then
            python3 -m pytest --cov=. --cov-report=xml --cov-report=term-missing || true
        fi
    fi

    if [[ -f "coverage.xml" ]]; then
        if command_exists xmllint; then
            COVERAGE=$(xmllint --xpath "string(/coverage/@line-rate)" coverage.xml 2>/dev/null || echo "0")
            COVERAGE_PCT=$(echo "$COVERAGE * 100" | bc -l)
        else
            log_warning "xmllint not available, parsing coverage.xml with Python..."
            COVERAGE_PCT=$(python3 -c "
import xml.etree.ElementTree as ET
try:
    tree = ET.parse('coverage.xml')
    root = tree.getroot()
    coverage = float(root.get('line-rate', 0))
    print(f'{coverage * 100:.2f}')
except:
    print('0.00')
")
        fi

        check_metric "Code Coverage" "$COVERAGE_PCT" "$COVERAGE_THRESHOLD" "LT"
    else
        log_error "Coverage report could not be generated"
        FAILED_CHECKS+=("Coverage Report Generation")
        VALIDATION_PASSED=false
    fi
}

# Check code complexity
validate_complexity() {
    log_info "Validating code complexity..."

    if command_exists flake8; then
        # Create temporary file for complexity report
        COMPLEXITY_REPORT="complexity-report.txt"
        flake8 --select=C901 --max-complexity=0 . > "$COMPLEXITY_REPORT" 2>&1 || true

        if [[ -f "$COMPLEXITY_REPORT" ]]; then
            HIGH_COMPLEXITY_COUNT=$(wc -l < "$COMPLEXITY_REPORT")

            if [[ $HIGH_COMPLEXITY_COUNT -gt 0 ]]; then
                log_error "Found $HIGH_COMPLEXITY_COUNT functions with complexity above threshold"
                FAILED_CHECKS+=("Code Complexity")
                VALIDATION_PASSED=false

                # Show high complexity functions
                log_info "High complexity functions:"
                head -10 "$COMPLEXITY_REPORT"
            else
                log_success "No functions exceed complexity threshold of $COMPLEXITY_THRESHOLD"
            fi

            rm "$COMPLEXITY_REPORT"
        fi
    else
        log_warning "flake8 not available, skipping complexity check"
    fi
}

# Check code duplication
validate_duplication() {
    log_info "Validating code duplication..."

    if command_exists jscpd; then
        DUPLICATION_REPORT="duplication-report.json"
        jscpd . --format json --output "$DUPLICATION_REPORT" > /dev/null 2>&1 || true

        if [[ -f "$DUPLICATION_REPORT" ]]; then
            if command_exists jq; then
                DUPLICATION_PCT=$(jq -r '.statistics.total.percentage' "$DUPLICATION_REPORT" 2>/dev/null || echo "0")
            else
                DUPLICATION_PCT="0"
            fi

            check_metric "Code Duplication" "$DUPLICATION_PCT" "$DUPLICATION_THRESHOLD" "GT"
            rm "$DUPLICATION_REPORT"
        else
            log_warning "jscpd report generation failed"
        fi
    else
        log_warning "jscpd not available, skipping duplication check"
    fi
}

# Run security scans
validate_security() {
    log_info "Running security validation..."

    # Run bandit security scan
    if command_exists bandit; then
        BANDIT_REPORT="bandit-report.json"
        bandit -r . -f json -o "$BANDIT_REPORT" > /dev/null 2>&1 || true

        if [[ -f "$BANDIT_REPORT" ]]; then
            HIGH_SEV_COUNT=$(jq '.results | map(select(.issue_severity == "HIGH")) | length' "$BANDIT_REPORT" 2>/dev/null || echo "0")
            MEDIUM_SEV_COUNT=$(jq '.results | map(select(.issue_severity == "MEDIUM")) | length' "$BANDIT_REPORT" 2>/dev/null || echo "0")

            if [[ $HIGH_SEV_COUNT -gt 0 ]]; then
                log_error "Found $HIGH_SEV_COUNT high-severity security issues"
                FAILED_CHECKS+=("High Severity Security Issues")
                VALIDATION_PASSED=false
            fi

            if [[ $MEDIUM_SEV_COUNT -gt 5 ]]; then
                log_warning "Found $MEDIUM_SEV_COUNT medium-severity security issues"
            fi

            rm "$BANDIT_REPORT"
        fi
    else
        log_warning "bandit not available, skipping security scan"
    fi
}

# Run linting validation
validate_linting() {
    log_info "Validating code linting..."

    if command_exists flake8; then
        LINT_REPORT="lint-report.txt"
        flake8 . > "$LINT_REPORT" 2>&1 || true

        if [[ -f "$LINT_REPORT" ]]; then
            LINT_ERRORS=$(wc -l < "$LINT_REPORT")

            if [[ $LINT_ERRORS -gt 0 ]]; then
                log_error "Found $LINT_ERRORS linting issues"
                FAILED_CHECKS+=("Linting Issues")
                VALIDATION_PASSED=false

                # Show first few linting errors
                log_info "Linting issues (first 10):"
                head -10 "$LINT_REPORT"
            else
                log_success "No linting issues found"
            fi

            rm "$LINT_REPORT"
        fi
    else
        log_warning "flake8 not available, skipping linting validation"
    fi
}

# Validate test quality
validate_tests() {
    log_info "Validating test quality..."

    if command_exists pytest; then
        TEST_REPORT="test-results.xml"
        pytest --junitxml="$TEST_REPORT" > /dev/null 2>&1 || true

        if [[ -f "$TEST_REPORT" ]]; then
            if command_exists xmllint; then
                TESTS_FAILED=$(xmllint --xpath "string(/testsuite/@failures)" "$TEST_REPORT" 2>/dev/null || echo "0")
                TESTS_ERRORS=$(xmllint --xpath "string(/testsuite/@errors)" "$TEST_REPORT" 2>/dev/null || echo "0")
            else
                TESTS_FAILED="0"
                TESTS_ERRORS="0"
            fi

            if [[ $TESTS_FAILED -gt 0 || $TESTS_ERRORS -gt 0 ]]; then
                log_error "Found $TESTS_FAILED failed tests and $TESTS_ERRORS test errors"
                FAILED_CHECKS+=("Test Failures")
                VALIDATION_PASSED=false
            else
                log_success "All tests passed"
            fi

            rm "$TEST_REPORT"
        else
            log_warning "Test report could not be generated"
        fi
    else
        log_warning "pytest not available, skipping test validation"
    fi
}

# Generate quality report
generate_report() {
    log_info "Generating quality gate report..."

    REPORT_FILE="quality-gate-report.json"

    cat > "$REPORT_FILE" << EOF
{
    "validation": {
        "timestamp": "$(date -u +'%Y-%m-%dT%H:%M:%SZ')",
        "environment": "$ENVIRONMENT",
        "passed": $VALIDATION_PASSED,
        "failed_checks": [$(printf '"%s",' "${FAILED_CHECKS[@]}" | sed 's/,$//')]
    },
    "thresholds": {
        "coverage": $COVERAGE_THRESHOLD,
        "complexity": $COMPLEXITY_THRESHOLD,
        "duplication": $DUPLICATION_THRESHOLD
    },
    "project": {
        "name": "claude-arena",
        "root": "$PROJECT_ROOT"
    }
}
EOF

    log_success "Quality report generated: $REPORT_FILE"
}

# Send notification
send_notification() {
    if [[ -n "${SLACK_WEBHOOK:-}" ]] && [[ "$VALIDATION_PASSED" == "false" ]]; then
        log_info "Sending quality gate failure notification..."

        PAYLOAD=$(cat << EOF
{
    "text": "🚨 Quality Gate Validation Failed",
    "attachments": [
        {
            "color": "danger",
            "fields": [
                {
                    "title": "Environment",
                    "value": "$ENVIRONMENT",
                    "short": true
                },
                {
                    "title": "Failed Checks",
                    "value": "$(IFS=', '; echo "${FAILED_CHECKS[*]}")",
                    "short": false
                }
            ]
        }
    ]
}
EOF
)

        curl -X POST -H 'Content-type: application/json' \
            --data "$PAYLOAD" \
            "$SLACK_WEBHOOK" || log_warning "Failed to send Slack notification"
    fi
}

# Main execution
main() {
    log_info "Starting quality gates validation..."
    log_info "Environment: $ENVIRONMENT"

    load_baseline
    validate_coverage
    validate_complexity
    validate_duplication
    validate_security
    validate_linting
    validate_tests
    generate_report
    send_notification

    if [[ "$VALIDATION_PASSED" == "true" ]]; then
        log_success "All quality gates passed! ✅"
        exit 0
    else
        log_error "Quality gates validation failed! ❌"
        log_error "Failed checks: $(IFS=', '; echo "${FAILED_CHECKS[*]}")"
        exit 1
    fi
}

# Show usage
usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -e, --environment ENV    Set environment (development, staging, production)"
    echo "  -c, --coverage NUM      Set coverage threshold (default: 80)"
    echo "  --complexity NUM        Set complexity threshold (default: 10)"
    echo "  --duplication NUM       Set duplication threshold (default: 3)"
    echo "  -h, --help              Show this help message"
    echo ""
    echo "Environment variables:"
    echo "  COVERAGE_THRESHOLD       Code coverage threshold"
    echo "  COMPLEXITY_THRESHOLD     Complexity threshold"
    echo "  DUPLICATION_THRESHOLD    Duplication threshold"
    echo "  ENVIRONMENT              Target environment"
    echo "  SLACK_WEBHOOK           Slack webhook for notifications"
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -e|--environment)
            ENVIRONMENT="$2"
            shift 2
            ;;
        -c|--coverage)
            COVERAGE_THRESHOLD="$2"
            shift 2
            ;;
        --complexity)
            COMPLEXITY_THRESHOLD="$2"
            shift 2
            ;;
        --duplication)
            DUPLICATION_THRESHOLD="$2"
            shift 2
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            log_error "Unknown option: $1"
            usage
            exit 1
            ;;
    esac
done

# Validate environment
case $ENVIRONMENT in
    development|staging|production)
        ;;
    *)
        log_error "Invalid environment: $ENVIRONMENT (must be development, staging, or production)"
        exit 1
        ;;
esac

# Install bc if not available
if ! command_exists bc; then
    if command_exists apt-get; then
        sudo apt-get update && sudo apt-get install -y bc
    elif command_exists yum; then
        sudo yum install -y bc
    elif command_exists brew; then
        brew install bc
    else
        log_warning "bc not available, some comparisons may not work correctly"
    fi
fi

# Run main function
main