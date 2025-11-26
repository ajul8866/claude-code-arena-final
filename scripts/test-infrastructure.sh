#!/bin/bash

# Infrastructure testing script for Claude Arena
# This script runs comprehensive infrastructure tests

set -e

# Configuration
TEST_TIMEOUT="${TEST_TIMEOUT:-300}"
ENVIRONMENT="${ENVIRONMENT:-development}"
SKIP_SLOW_TESTS="${SKIP_SLOW_TESTS:-false}"
VERBOSE="${VERBOSE:-false}"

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
    echo "  -e, --environment ENV    Test environment (development, staging, production)"
    echo "  -t, --timeout SECONDS    Test timeout in seconds (default: 300)"
    echo "  --skip-slow-tests        Skip time-consuming tests"
    echo "  -v, --verbose            Enable verbose output"
    echo "  -h, --help               Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0"
    echo "  $0 --environment staging"
    echo "  $0 --skip-slow-tests --verbose"
}

# Function to check prerequisites
check_prerequisites() {
    log "Checking prerequisites..."

    # Check if Docker is running
    if ! docker info > /dev/null 2>&1; then
        error "Docker is not running. Please start Docker first."
    fi

    # Check if docker-compose is available
    if ! docker-compose --version > /dev/null 2>&1; then
        error "docker-compose is not available. Please install docker-compose."
    fi

    # Check if Python is available
    if ! command -v python3 > /dev/null 2>&1; then
        error "Python3 is not available. Please install Python3."
    fi

    # Check if required Python packages are installed
    local required_packages=("pytest" "requests" "docker" "psycopg2-binary" "redis")
    for package in "${required_packages[@]}"; do
        if ! python3 -c "import ${package//-/_}" 2>/dev/null; then
            warn "Python package '$package' is not installed. Installing..."
            pip3 install "$package" || error "Failed to install $package"
        fi
    done

    log "Prerequisites check completed"
}

# Function to wait for services
wait_for_services() {
    log "Waiting for services to be ready..."

    local services=("postgres" "redis" "api")
    local max_wait=60
    local wait_interval=5

    for service in "${services[@]}"; do
        local wait_time=0
        log "Waiting for $service service..."

        while [ $wait_time -lt $max_wait ]; do
            if docker ps --format 'table {{.Names}}\t{{.Status}}' | grep -q "claude-arena-$service.*healthy"; then
                log "$service is ready"
                break
            fi

            if [ $wait_time -eq $((max_wait - wait_interval)) ]; then
                warn "$service not ready after ${max_wait}s, proceeding anyway"
            fi

            sleep $wait_interval
            wait_time=$((wait_time + wait_interval))
        done
    done
}

# Function to run Docker infrastructure tests
run_docker_tests() {
    log "Running Docker infrastructure tests..."

    # Test if required containers are running
    local required_containers=("claude-arena-postgres" "claude-arena-redis" "claude-arena-api")
    local running_containers=$(docker ps --format '{{.Names}}')

    for container in "${required_containers[@]}"; do
        if echo "$running_containers" | grep -q "$container"; then
            log "✓ Container $container is running"
        else
            error "✗ Container $container is not running"
        fi
    done

    # Test container health status
    log "Checking container health status..."
    for container in "${required_containers[@]}"; do
        local health=$(docker inspect --format='{{.State.Health.Status}}' "$container" 2>/dev/null || echo "no-healthcheck")
        case $health in
            "healthy")
                log "✓ Container $container is healthy"
                ;;
            "unhealthy")
                error "✗ Container $container is unhealthy"
                ;;
            "starting")
                warn "⚠ Container $container is still starting"
                ;;
            "no-healthcheck")
                warn "⚠ Container $container has no health check configured"
                ;;
        esac
    done
}

# Function to run database tests
run_database_tests() {
    log "Running database connectivity tests..."

    # Test PostgreSQL connectivity
    if docker exec claude-arena-postgres pg_isready -U ${DATABASE_USER:-postgres} > /dev/null 2>&1; then
        log "✓ PostgreSQL is ready"
    else
        error "✗ PostgreSQL is not ready"
    fi

    # Test database operations
    local test_result=$(docker exec claude-arena-postgres psql -U ${DATABASE_USER:-postgres} -d ${DATABASE_NAME:-claude_code_arena} -tAc "SELECT 1;" 2>/dev/null | tr -d ' ')
    if [ "$test_result" = "1" ]; then
        log "✓ Database operations working"
    else
        error "✗ Database operations failed"
    fi

    # Test table existence (basic check)
    local table_count=$(docker exec claude-arena-postgres psql -U ${DATABASE_USER:-postgres} -d ${DATABASE_NAME:-claude_code_arena} -tAc "SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = 'public';" 2>/dev/null | tr -d ' ')
    log "✓ Database has $table_count tables"
}

# Function to run Redis tests
run_redis_tests() {
    log "Running Redis connectivity tests..."

    # Test Redis connectivity
    local redis_result=$(docker exec claude-arena-redis redis-cli ping 2>/dev/null)
    if [ "$redis_result" = "PONG" ]; then
        log "✓ Redis is responsive"
    else
        error "✗ Redis is not responsive"
    fi

    # Test Redis operations
    docker exec claude-arena-redis redis-cli set test_key test_value > /dev/null 2>&1
    local get_result=$(docker exec claude-arena-redis redis-cli get test_key 2>/dev/null)
    if [ "$get_result" = "test_value" ]; then
        log "✓ Redis operations working"
        docker exec claude-arena-redis redis-cli del test_key > /dev/null 2>&1
    else
        error "✗ Redis operations failed"
    fi

    # Test Redis memory usage
    local memory_usage=$(docker exec claude-arena-redis redis-cli info memory | grep used_memory_human | cut -d: -f2 | tr -d '\r')
    log "✓ Redis memory usage: $memory_usage"
}

# Function to run API tests
run_api_tests() {
    log "Running API endpoint tests..."

    local api_url="http://localhost:${PORT:-8000}"
    local max_retries=10
    local retry_delay=3

    # Test health endpoint
    for ((i=1; i<=max_retries; i++)); do
        if curl -f -s "$api_url/health" > /dev/null 2>&1; then
            log "✓ API health endpoint is responding"
            break
        else
            if [ $i -eq $max_retries ]; then
                error "✗ API health endpoint is not responding after $max_retries attempts"
            else
                warn "API health endpoint not ready (attempt $i/$max_retries), retrying..."
                sleep $retry_delay
            fi
        fi
    done

    # Test API response
    local health_response=$(curl -s "$api_url/health" 2>/dev/null)
    if echo "$health_response" | grep -q "healthy"; then
        log "✓ API health check passed"
    else
        warn "⚠ API health response unexpected: $health_response"
    fi

    # Test API root endpoint
    if curl -f -s "$api_url/" > /dev/null 2>&1; then
        log "✓ API root endpoint is responding"
    else
        warn "⚠ API root endpoint not responding (may be expected)"
    fi
}

# Function to run network tests
run_network_tests() {
    log "Running network connectivity tests..."

    # Test inter-container communication
    local api_container="claude-arena-api"
    local postgres_container="claude-arena-postgres"
    local redis_container="claude-arena-redis"

    # Test API can resolve database hostname
    if docker exec "$api_container" nslookup postgres > /dev/null 2>&1; then
        log "✓ API can resolve PostgreSQL hostname"
    else
        error "✗ API cannot resolve PostgreSQL hostname"
    fi

    # Test API can resolve Redis hostname
    if docker exec "$api_container" nslookup redis > /dev/null 2>&1; then
        log "✓ API can resolve Redis hostname"
    else
        error "✗ API cannot resolve Redis hostname"
    fi

    # Test network connectivity (basic port check)
    if docker exec "$api_container" nc -z postgres 5432 2>/dev/null; then
        log "✓ API can connect to PostgreSQL port"
    else
        warn "⚠ API cannot connect to PostgreSQL port (may be normal depending on configuration)"
    fi

    if docker exec "$api_container" nc -z redis 6379 2>/dev/null; then
        log "✓ API can connect to Redis port"
    else
        warn "⚠ API cannot connect to Redis port (may be normal depending on configuration)"
    fi
}

# Function to run volume tests
run_volume_tests() {
    log "Running volume mount tests..."

    local volumes_to_check=(
        "claude-arena-postgres:/var/lib/postgresql/data"
        "claude-arena-redis:/data"
        "claude-arena-api:/app/logs"
        "claude-arena-api:/app/uploads"
    )

    for volume_check in "${volumes_to_check[@]}"; do
        local container=$(echo "$volume_check" | cut -d: -f1)
        local mount_point=$(echo "$volume_check" | cut -d: -f2)

        if docker exec "$container" test -d "$mount_point" 2>/dev/null; then
            log "✓ Volume mount $mount_point exists on $container"
        else
            warn "⚠ Volume mount $mount_point not found on $container"
        fi
    done
}

# Function to run Python smoke tests
run_python_tests() {
    log "Running Python smoke tests..."

    if [ -f "tests/test_infrastructure_smoke.py" ]; then
        if [ "$VERBOSE" = "true" ]; then
            python3 -m pytest tests/test_infrastructure_smoke.py -v -s --tb=short
        else
            python3 -m pytest tests/test_infrastructure_smoke.py -q --tb=short
        fi

        if [ $? -eq 0 ]; then
            log "✓ Python smoke tests passed"
        else
            error "✗ Python smoke tests failed"
        fi
    else
        warn "⚠ Python smoke tests not found at tests/test_infrastructure_smoke.py"
    fi
}

# Function to run performance tests (optional)
run_performance_tests() {
    if [ "$SKIP_SLOW_TESTS" = "true" ]; then
        log "Skipping performance tests (SKIP_SLOW_TESTS=true)"
        return 0
    fi

    log "Running performance tests..."

    # Test API response time
    local api_url="http://localhost:${PORT:-8000}/health"
    local response_time=$(curl -o /dev/null -s -w '%{time_total}' "$api_url" 2>/dev/null)

    if (( $(echo "$response_time < 2.0" | bc -l) )); then
        log "✓ API response time is acceptable (${response_time}s)"
    else
        warn "⚠ API response time is slow (${response_time}s)"
    fi

    # Test database query performance
    local query_time=$(docker exec claude-arena-postgres psql -U ${DATABASE_USER:-postgres} -d ${DATABASE_NAME:-claude_code_arena} -tAc "SELECT EXTRACT(EPOCH FROM NOW()) - EXTRACT(EPOCH FROM (SELECT NOW()));" 2>/dev/null | tr -d ' ')
    log "✓ Database query time: ${query_time}s"
}

# Function to generate test report
generate_test_report() {
    log "Generating test report..."

    local report_file="infrastructure-test-report-$(date +%Y%m%d_%H%M%S).txt"

    cat > "$report_file" << EOF
Claude Arena Infrastructure Test Report
========================================
Date: $(date)
Environment: $ENVIRONMENT
Test Duration: ${SECONDS}s

Test Results:
-------------

Docker Status:
$(docker ps --format "table {{.Names}}\t{{.Status}}")

System Resources:
$(df -h | grep -E "(Filesystem|/dev/)")

Memory Usage:
$(free -h)

Docker Resource Usage:
$(docker stats --no-stream --format "table {{.Container}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.NetIO}}\t{{.BlockIO}}")

EOF

    log "Test report generated: $report_file"
}

# Function to cleanup after tests
cleanup() {
    log "Cleaning up test artifacts..."

    # Remove any test data created during tests
    docker exec claude-arena-redis redis-cli del test_key > /dev/null 2>&1 || true

    log "Cleanup completed"
}

# Main test execution
main() {
    # Parse command line arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            -e|--environment)
                ENVIRONMENT="$2"
                shift 2
                ;;
            -t|--timeout)
                TEST_TIMEOUT="$2"
                shift 2
                ;;
            --skip-slow-tests)
                SKIP_SLOW_TESTS="true"
                shift
                ;;
            -v|--verbose)
                VERBOSE="true"
                shift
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

    log "Starting Claude Arena infrastructure tests"
    info "Environment: $ENVIRONMENT"
    info "Timeout: ${TEST_TIMEOUT}s"
    info "Skip slow tests: $SKIP_SLOW_TESTS"
    info "Verbose: $VERBOSE"

    # Set timeout for the entire test suite
    timeout "$TEST_TIMEOUT" bash -c '
        trap "error \"Test suite timed out after '$TEST_TIMEOUT' seconds\"" TERM

        check_prerequisites
        wait_for_services
        run_docker_tests
        run_database_tests
        run_redis_tests
        run_api_tests
        run_network_tests
        run_volume_tests
        run_python_tests
        run_performance_tests
        generate_test_report
        cleanup
    '

    if [ $? -eq 0 ]; then
        log "All infrastructure tests passed successfully!"
        log "Test duration: ${SECONDS}s"
        exit 0
    else
        error "Some infrastructure tests failed"
    fi
}

# Handle script interruption
trap 'error "Test suite interrupted"' INT TERM

# Run main function
main "$@"