#!/bin/bash

# Deployment script for Claude Arena
# This script handles deployment to different environments

set -e

# Configuration
ENVIRONMENT="${1:-development}"
VERSION="${2:-latest}"
HEALTH_CHECK_TIMEOUT="${HEALTH_CHECK_TIMEOUT:-300}"
ROLLBACK_ON_FAILURE="${ROLLBACK_ON_FAILURE:-true}"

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
    echo "Usage: $0 <environment> [version] [options]"
    echo ""
    echo "Environments:"
    echo "  development   Deploy to development environment"
    echo "  staging       Deploy to staging environment"
    echo "  production    Deploy to production environment"
    echo ""
    echo "Options:"
    echo "  --skip-tests      Skip pre-deployment tests"
    echo "  --no-rollback     Don't rollback on failure"
    echo "  --dry-run         Show what would be deployed without making changes"
    echo "  -h, --help        Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 development"
    echo "  $0 staging v1.2.3"
    echo "  $0 production latest --skip-tests"
}

# Function to validate environment
validate_environment() {
    local env="$1"

    case $env in
        development|staging|production)
            return 0
            ;;
        *)
            error "Invalid environment: $env. Must be one of: development, staging, production"
            ;;
    esac
}

# Function to pre-deployment checks
pre_deployment_checks() {
    local env="$1"

    log "Running pre-deployment checks for $env environment"

    # Check if required environment variables are set
    case $env in
        production)
            if [ -z "$DATABASE_URL" ] || [ -z "$SECRET_KEY" ]; then
                error "Production environment requires DATABASE_URL and SECRET_KEY to be set"
            fi
            ;;
    esac

    # Check if Docker is running
    if ! docker info > /dev/null 2>&1; then
        error "Docker is not running"
    fi

    # Check if docker-compose is available
    if ! docker-compose --version > /dev/null 2>&1; then
        error "docker-compose is not available"
    fi

    # Check if configuration files exist
    if [ ! -f "docker-compose.yml" ]; then
        error "docker-compose.yml not found"
    fi

    # Environment-specific configuration files
    local env_compose_file="docker-compose.${env}.yml"
    if [ -f "$env_compose_file" ]; then
        log "Using environment-specific configuration: $env_compose_file"
        COMPOSE_FILES="-f docker-compose.yml -f $env_compose_file"
    else
        COMPOSE_FILES="-f docker-compose.yml"
    fi

    log "Pre-deployment checks completed"
}

# Function to run tests
run_tests() {
    local skip_tests="$1"

    if [ "$skip_tests" = "true" ]; then
        warn "Skipping pre-deployment tests"
        return 0
    fi

    log "Running pre-deployment tests..."

    # Run unit tests
    if ! pytest tests/ -v --tb=short; then
        error "Unit tests failed"
    fi

    # Run integration tests
    if ! pytest tests/integration/ -v --tb=short; then
        error "Integration tests failed"
    fi

    log "All tests passed"
}

# Function to backup current deployment
backup_deployment() {
    local env="$1"

    if [ "$env" = "development" ]; then
        log "Skipping backup for development environment"
        return 0
    fi

    log "Creating backup of current deployment..."

    local backup_name="pre_deployment_backup_$(date +%Y%m%d_%H%M%S)"
    local backup_dir="backups/$backup_name"

    mkdir -p "$backup_dir"

    # Backup database
    if docker ps --format 'table {{.Names}}' | grep -q "claude-arena-postgres"; then
        docker exec claude-arena-postgres pg_dump -U ${DATABASE_USER:-postgres} ${DATABASE_NAME:-claude_code_arena} | gzip > "$backup_dir/postgres_backup.sql.gz"
    fi

    # Backup Redis
    if docker ps --format 'table {{.Names}}' | grep -q "claude-arena-redis"; then
        docker exec claude-arena-redis redis-cli --rdb /tmp/dump.rdb
        docker cp claude-arena-redis:/tmp/dump.rdb "$backup_dir/redis_backup.rdb"
    fi

    # Backup configuration
    cp docker-compose.yml "$backup_dir/"
    cp .env* "$backup_dir/" 2>/dev/null || true

    log "Backup created: $backup_dir"
}

# Function to build images
build_images() {
    local version="$1"

    log "Building Docker images..."

    # Build with version tag
    export BUILD_VERSION="$version"

    if ! docker-compose ${COMPOSE_FILES} build; then
        error "Failed to build Docker images"
    fi

    log "Docker images built successfully"
}

# Function to deploy services
deploy_services() {
    local env="$1"
    local version="$2"
    local dry_run="$3"

    if [ "$dry_run" = "true" ]; then
        info "DRY RUN: Would deploy services to $env environment"
        info "DRY RUN: docker-compose ${COMPOSE_FILES} up -d"
        return 0
    fi

    log "Deploying services to $env environment..."

    # Set environment variables
    export DEPLOYMENT_ENVIRONMENT="$env"
    export DEPLOYMENT_VERSION="$version"
    export DEPLOYMENT_TIMESTAMP="$(date -Iseconds)"

    # Deploy services
    if ! docker-compose ${COMPOSE_FILES} up -d; then
        error "Failed to deploy services"
    fi

    log "Services deployed successfully"
}

# Function to wait for health checks
wait_for_health_checks() {
    local timeout="$1"
    local dry_run="$2"

    if [ "$dry_run" = "true" ]; then
        info "DRY RUN: Would wait for health checks"
        return 0
    fi

    log "Waiting for services to become healthy..."

    local services=("postgres" "redis" "app" "api")
    local max_attempts=$((timeout / 10))
    local attempt=0

    while [ $attempt -lt $max_attempts ]; do
        local all_healthy=true

        for service in "${services[@]}"; do
            if docker ps --format 'table {{.Names}}\t{{.Status}}' | grep -q "claude-arena-$service"; then
                local status=$(docker ps --format 'table {{.Names}}\t{{.Status}}' | grep "claude-arena-$service" | awk '{print $3}')
                if [[ ! "$status" =~ "healthy" ]]; then
                    all_healthy=false
                    break
                fi
            fi
        done

        if [ "$all_healthy" = "true" ]; then
            log "All services are healthy"
            return 0
        fi

        attempt=$((attempt + 1))
        sleep 10
    done

    error "Health checks failed after $timeout seconds"
}

# Function to run post-deployment tests
run_post_deployment_tests() {
    local env="$1"

    if [ "$env" = "development" ]; then
        log "Skipping post-deployment tests for development environment"
        return 0
    fi

    log "Running post-deployment tests..."

    # Test database connectivity
    if ! docker exec claude-arena-postgres pg_isready -U ${DATABASE_USER:-postgres} > /dev/null 2>&1; then
        error "PostgreSQL health check failed"
    fi

    # Test Redis connectivity
    if ! docker exec claude-arena-redis redis-cli ping > /dev/null 2>&1; then
        error "Redis health check failed"
    fi

    # Test API endpoints
    local api_url="http://localhost:${PORT:-8000}"
    if ! curl -f "$api_url/health" > /dev/null 2>&1; then
        error "API health check failed"
    fi

    log "Post-deployment tests passed"
}

# Function to rollback deployment
rollback_deployment() {
    local env="$1"

    if [ "$ROLLBACK_ON_FAILURE" != "true" ]; then
        warn "Rollback is disabled"
        return 0
    fi

    log "Rolling back deployment..."

    # Find the most recent backup
    local latest_backup=$(ls -t backups/ | head -1)
    if [ -z "$latest_backup" ]; then
        error "No backup found for rollback"
    fi

    log "Rolling back to backup: $latest_backup"

    # Restore from backup
    if [ -f "backups/$latest_backup/docker-compose.yml" ]; then
        cp "backups/$latest_backup/docker-compose.yml" ./
    fi

    # Restart services with previous configuration
    if ! docker-compose ${COMPOSE_FILES} down && docker-compose ${COMPOSE_FILES} up -d; then
        error "Rollback failed"
    fi

    log "Rollback completed"
}

# Function to cleanup old containers and images
cleanup() {
    log "Cleaning up old containers and images..."

    # Remove stopped containers
    docker container prune -f > /dev/null 2>&1 || true

    # Remove unused images
    docker image prune -f > /dev/null 2>&1 || true

    # Remove unused volumes (only in development)
    if [ "$ENVIRONMENT" = "development" ]; then
        docker volume prune -f > /dev/null 2>&1 || true
    fi

    log "Cleanup completed"
}

# Function to show deployment status
show_deployment_status() {
    log "Deployment Status:"
    echo ""

    docker-compose ps

    echo ""
    log "Service URLs:"
    echo "  API: http://localhost:${PORT:-8000}"
    echo "  Grafana: http://localhost:3001"
    echo "  Prometheus: http://localhost:9090"
}

# Main deployment function
main() {
    # Parse command line arguments
    local skip_tests="false"
    local dry_run="false"

    while [[ $# -gt 0 ]]; do
        case $1 in
            --skip-tests)
                skip_tests="true"
                shift
                ;;
            --no-rollback)
                ROLLBACK_ON_FAILURE="false"
                shift
                ;;
            --dry-run)
                dry_run="true"
                shift
                ;;
            -h|--help)
                usage
                exit 0
                ;;
            -*)
                error "Unknown option: $1. Use -h for help."
                ;;
            *)
                if [ -z "$ENVIRONMENT" ]; then
                    ENVIRONMENT="$1"
                elif [ -z "$VERSION" ]; then
                    VERSION="$1"
                else
                    error "Too many arguments. Use -h for help."
                fi
                shift
                ;;
        esac
    done

    # Validate environment
    validate_environment "$ENVIRONMENT"

    log "Starting Claude Arena deployment"
    info "Environment: $ENVIRONMENT"
    info "Version: $VERSION"

    if [ "$dry_run" = "true" ]; then
        warn "DRY RUN MODE - No changes will be made"
    fi

    # Deployment workflow
    pre_deployment_checks "$ENVIRONMENT"
    run_tests "$skip_tests"
    backup_deployment "$ENVIRONMENT"
    build_images "$VERSION"
    deploy_services "$ENVIRONMENT" "$VERSION" "$dry_run"
    wait_for_health_checks "$HEALTH_CHECK_TIMEOUT" "$dry_run"
    run_post_deployment_tests "$ENVIRONMENT"
    cleanup
    show_deployment_status

    if [ "$dry_run" != "true" ]; then
        log "Deployment completed successfully!"
        log "Deployed Claude Arena v$VERSION to $ENVIRONMENT environment"
    else
        log "DRY RUN completed successfully!"
    fi
}

# Handle script interruption
trap 'error "Deployment process interrupted"' INT TERM

# Set error handling
set -e
trap 'error "Deployment failed with exit code $?"' ERR

# Run main function
main "$@"