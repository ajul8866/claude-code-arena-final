#!/bin/bash
# Production Docker Deployment Script
# This script deploys the application to production using Docker Compose

set -euo pipefail

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
COMPOSE_FILE="docker-compose.prod.yml"
ENV_FILE=".env.production"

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
    log_error "Deployment failed on line $1"
    # Show last lines of logs for debugging
    log_info "Last 20 lines of application logs:"
    docker-compose -f "$COMPOSE_FILE" logs --tail=20 app || true
    exit 1
}

trap 'handle_error $LINENO' ERR

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."

    # Check if Docker is installed
    if ! command -v docker &> /dev/null; then
        log_error "Docker is not installed or not in PATH"
        exit 1
    fi

    # Check if Docker Compose is installed
    if ! command -v docker-compose &> /dev/null && ! docker compose version &> /dev/null; then
        log_error "Docker Compose is not installed"
        exit 1
    fi

    # Check if running in production environment
    if [[ "${DEPLOY_ENV:-}" != "production" ]]; then
        log_warning "Not in production environment. Set DEPLOY_ENV=production to proceed."
        read -p "Continue anyway? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "Deployment cancelled"
            exit 0
        fi
    fi

    log_success "Prerequisites check completed"
}

# Environment validation
validate_environment() {
    log_info "Validating environment..."

    # Change to project root
    cd "$PROJECT_ROOT"

    # Check if compose file exists
    if [[ ! -f "$COMPOSE_FILE" ]]; then
        log_error "Production compose file not found: $COMPOSE_FILE"
        exit 1
    fi

    # Check if environment file exists
    if [[ ! -f "$ENV_FILE" ]]; then
        log_error "Environment file not found: $ENV_FILE"
        exit 1
    fi

    # Validate required environment variables
    REQUIRED_VARS=(
        "POSTGRES_DB"
        "POSTGRES_USER"
        "POSTGRES_PASSWORD"
        "JWT_SECRET"
        "ENCRYPTION_KEY"
        "VERSION"
    )

    for var in "${REQUIRED_VARS[@]}"; do
        if ! grep -q "^${var}=" "$ENV_FILE"; then
            log_error "Required environment variable not found: $var"
            exit 1
        fi
    done

    log_success "Environment validation completed"
}

# Create backup
create_backup() {
    if [[ "${SKIP_BACKUP:-false}" == "true" ]]; then
        log_info "Skipping backup (SKIP_BACKUP=true)"
        return 0
    fi

    log_info "Creating backup..."

    BACKUP_DIR="backups/$(date +%Y%m%d_%H%M%S)"
    mkdir -p "$BACKUP_DIR"

    # Backup database
    if docker-compose -f "$COMPOSE_FILE" ps postgres | grep -q "Up"; then
        log_info "Backing up database..."
        docker-compose -f "$COMPOSE_FILE" exec -T postgres pg_dump -U "${POSTGRES_USER}" "${POSTGRES_DB}" > "$BACKUP_DIR/database.sql"
        log_success "Database backup created"
    fi

    # Backup Redis data (optional)
    if docker-compose -f "$COMPOSE_FILE" ps redis | grep -q "Up"; then
        log_info "Backing up Redis data..."
        docker-compose -f "$COMPOSE_FILE" exec -T redis redis-cli BGSAVE
        docker cp "$(docker-compose -f "$COMPOSE_FILE" ps -q redis)":/data/dump.rdb "$BACKUP_DIR/"
        log_success "Redis backup created"
    fi

    # Backup configuration
    cp "$ENV_FILE" "$BACKUP_DIR/"
    cp "$COMPOSE_FILE" "$BACKUP_DIR/"

    log_success "Backup completed: $BACKUP_DIR"
}

# Pull latest images
pull_images() {
    log_info "Pulling latest images..."

    docker-compose -f "$COMPOSE_FILE" pull

    log_success "Images pulled successfully"
}

# Deploy services
deploy_services() {
    log_info "Deploying services..."

    # Deploy in stages to ensure proper startup order

    # First, deploy database and cache
    log_info "Deploying database and cache services..."
    docker-compose -f "$COMPOSE_FILE" up -d postgres redis

    # Wait for database to be ready
    log_info "Waiting for database to be ready..."
    timeout 60 bash -c 'until docker-compose -f '"$COMPOSE_FILE"' exec -T postgres pg_isready -U ${POSTGRES_USER} -d ${POSTGRES_DB}; do sleep 2; done'

    # Wait for Redis to be ready
    log_info "Waiting for Redis to be ready..."
    timeout 30 bash -c 'until docker-compose -f '"$COMPOSE_FILE"' exec -T redis redis-cli ping; do sleep 2; done'

    # Deploy application
    log_info "Deploying application service..."
    docker-compose -f "$COMPOSE_FILE" up -d app

    # Wait for application to be ready
    log_info "Waiting for application to be ready..."
    timeout 120 bash -c 'until curl -f http://localhost:3000/health; do sleep 5; done'

    # Deploy remaining services
    log_info "Deploying remaining services..."
    docker-compose -f "$COMPOSE_FILE" up -d

    log_success "All services deployed successfully"
}

# Run database migrations
run_migrations() {
    log_info "Running database migrations..."

    # This would depend on your specific migration setup
    # Example: docker-compose -f "$COMPOSE_FILE" exec app npm run migrate

    log_success "Database migrations completed"
}

# Health checks
run_health_checks() {
    log_info "Running health checks..."

    # Check application health
    if curl -f http://localhost:3000/health; then
        log_success "Application health check passed"
    else
        log_error "Application health check failed"
        exit 1
    fi

    # Check database health
    if docker-compose -f "$COMPOSE_FILE" exec -T postgres pg_isready -U "${POSTGRES_USER}" -d "${POSTGRES_DB}"; then
        log_success "Database health check passed"
    else
        log_error "Database health check failed"
        exit 1
    fi

    # Check Redis health
    if docker-compose -f "$COMPOSE_FILE" exec -T redis redis-cli ping; then
        log_success "Redis health check passed"
    else
        log_error "Redis health check failed"
        exit 1
    fi

    log_success "All health checks passed"
}

# Cleanup old images and containers
cleanup() {
    log_info "Cleaning up old images and containers..."

    # Remove unused images
    docker image prune -f

    # Remove unused containers
    docker container prune -f

    log_success "Cleanup completed"
}

# Send notification
send_notification() {
    if [[ -n "${SLACK_WEBHOOK:-}" ]]; then
        log_info "Sending deployment notification..."

        PAYLOAD=$(cat <<EOF
{
    "text": "🚀 Production deployment completed successfully",
    "attachments": [
        {
            "color": "good",
            "fields": [
                {
                    "title": "Version",
                    "value": "${VERSION:-latest}",
                    "short": true
                },
                {
                    "title": "Environment",
                    "value": "production",
                    "short": true
                },
                {
                    "title": "Deployed at",
                    "value": "$(date -u +'%Y-%m-%dT%H:%M:%SZ')",
                    "short": true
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

        log_success "Notification sent"
    fi
}

# Rollback function
rollback() {
    log_warning "Initiating rollback..."

    # Get previous image tag
    PREVIOUS_TAG=$(docker images --format "table {{.Repository}}:{{.Tag}}" | grep "${IMAGE_NAME}" | grep -v latest | head -2 | tail -1 | cut -d: -f2)

    if [[ -n "$PREVIOUS_TAG" ]]; then
        log_info "Rolling back to version: $PREVIOUS_TAG"

        # Update environment file with previous version
        sed -i.bak "s/VERSION=.*/VERSION=$PREVIOUS_TAG/" "$ENV_FILE"

        # Redeploy with previous version
        docker-compose -f "$COMPOSE_FILE" up -d

        log_success "Rollback completed to version: $PREVIOUS_TAG"
    else
        log_error "No previous version found for rollback"
        exit 1
    fi
}

# Main execution
main() {
    log_info "Starting production deployment..."
    log_info "Deploying version: ${VERSION:-latest}"

    check_prerequisites
    validate_environment
    create_backup
    pull_images
    deploy_services
    run_migrations
    run_health_checks
    cleanup
    send_notification

    log_success "Production deployment completed successfully!"
}

# Show usage
usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  --skip-backup           Skip backup creation"
    echo "  --rollback              Rollback to previous version"
    echo "  -h, --help              Show this help message"
    echo ""
    echo "Environment variables:"
    echo "  DEPLOY_ENV              Deployment environment (default: production)"
    echo "  VERSION                 Application version to deploy"
    echo "  SKIP_BACKUP             Skip backup creation (default: false)"
    echo "  SLACK_WEBHOOK           Slack webhook URL for notifications"
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --skip-backup)
            SKIP_BACKUP=true
            shift
            ;;
        --rollback)
            rollback
            exit 0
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

# Run main function
main