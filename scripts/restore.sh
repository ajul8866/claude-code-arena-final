#!/bin/bash

# Restore script for Claude Arena infrastructure
# This script restores backups of PostgreSQL database, Redis data, and application files

set -e

# Configuration
BACKUP_FILE="${1:-}"
RESTORE_DIR="${RESTORE_DIR:-/tmp/claude_arena_restore}"
FORCE_RESTORE="${FORCE_RESTORE:-false}"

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
    echo "Usage: $0 <backup_file.tar.gz> [options]"
    echo ""
    echo "Options:"
    echo "  -f, --force    Force restore without confirmation"
    echo "  -h, --help     Show this help message"
    echo ""
    echo "Environment variables:"
    echo "  RESTORE_DIR    Directory for temporary restore files (default: /tmp/claude_arena_restore)"
    echo "  FORCE_RESTORE  Skip confirmation prompts (default: false)"
    echo ""
    echo "Example:"
    echo "  $0 /backups/claude_arena_backup_20231201_120000.tar.gz"
    echo "  FORCE_RESTORE=true $0 /backups/claude_arena_backup_20231201_120000.tar.gz"
}

# Function to confirm restore operation
confirm_restore() {
    if [ "$FORCE_RESTORE" = "true" ]; then
        return 0
    fi

    echo ""
    warn "This will restore the Claude Arena infrastructure from backup."
    warn "All current data will be overwritten!"
    echo ""
    read -p "Are you sure you want to continue? (type 'yes' to confirm): " confirmation

    if [ "$confirmation" != "yes" ]; then
        log "Restore operation cancelled by user"
        exit 0
    fi
}

# Function to validate backup file
validate_backup_file() {
    local backup_file="$1"

    if [ -z "$backup_file" ]; then
        error "Backup file is required. Use -h for help."
    fi

    if [ ! -f "$backup_file" ]; then
        error "Backup file not found: $backup_file"
    fi

    # Verify it's a tar.gz file
    if [[ ! "$backup_file" =~ \.tar\.gz$ ]]; then
        error "Invalid backup file format. Expected .tar.gz file"
    fi

    # Check if checksum file exists
    local checksum_file="${backup_file}.sha256"
    if [ -f "$checksum_file" ]; then
        log "Verifying backup integrity..."
        if ! sha256sum -c "$checksum_file" > /dev/null 2>&1; then
            error "Backup file integrity check failed"
        fi
        log "Backup integrity verified"
    else
        warn "Checksum file not found. Skipping integrity verification."
    fi

    log "Backup file validation completed"
}

# Function to extract backup
extract_backup() {
    local backup_file="$1"

    log "Extracting backup file..."

    # Create restore directory
    mkdir -p "$RESTORE_DIR"

    # Extract backup
    if ! tar -xzf "$backup_file" -C "$RESTORE_DIR"; then
        error "Failed to extract backup file"
    fi

    # Find the backup directory
    BACKUP_DIR=$(find "$RESTORE_DIR" -name "claude_arena_backup_*" -type d | head -1)
    if [ -z "$BACKUP_DIR" ]; then
        error "Invalid backup format: backup directory not found"
    fi

    # Check for manifest file
    if [ ! -f "$BACKUP_DIR/manifest.json" ]; then
        error "Invalid backup format: manifest.json not found"
    fi

    log "Backup extracted to: $BACKUP_DIR"
}

# Function to display backup information
display_backup_info() {
    local backup_dir="$1"

    log "Backup Information:"

    if [ -f "$backup_dir/manifest.json" ]; then
        # Parse and display manifest information
        local timestamp=$(jq -r '.timestamp' "$backup_dir/manifest.json" 2>/dev/null || echo "Unknown")
        local version=$(jq -r '.version' "$backup_dir/manifest.json" 2>/dev/null || echo "Unknown")

        echo "  Timestamp: $timestamp"
        echo "  Version: $version"
    fi

    echo ""
    echo "Backup contents:"
    ls -la "$backup_dir" | grep -v "^total" | awk '{print "  " $9 " (" $5 " bytes)"}'
    echo ""
}

# Function to stop services
stop_services() {
    log "Stopping Claude Arena services..."

    if [ -f "docker-compose.yml" ]; then
        docker-compose down || true
    fi

    log "Services stopped"
}

# Function to restore PostgreSQL
restore_postgres() {
    local backup_dir="$1"

    log "Restoring PostgreSQL database..."

    local postgres_backup="$backup_dir/postgres_backup.sql.gz"
    if [ ! -f "$postgres_backup" ]; then
        error "PostgreSQL backup not found: $postgres_backup"
    fi

    # Start PostgreSQL container
    docker-compose up -d postgres

    # Wait for PostgreSQL to be ready
    log "Waiting for PostgreSQL to be ready..."
    local max_attempts=30
    local attempt=0

    while [ $attempt -lt $max_attempts ]; do
        if docker exec claude-arena-postgres pg_isready -U ${DATABASE_USER:-postgres} > /dev/null 2>&1; then
            break
        fi
        attempt=$((attempt + 1))
        sleep 2
    done

    if [ $attempt -eq $max_attempts ]; then
        error "PostgreSQL did not become ready within expected time"
    fi

    # Drop existing database and recreate
    log "Recreating database..."
    docker exec claude-arena-postgres psql -U ${DATABASE_USER:-postgres} -c "DROP DATABASE IF EXISTS ${DATABASE_NAME:-claude_code_arena};" || true
    docker exec claude-arena-postgres psql -U ${DATABASE_USER:-postgres} -c "CREATE DATABASE ${DATABASE_NAME:-claude_code_arena};" || true

    # Restore database
    log "Restoring database data..."
    gunzip -c "$postgres_backup" | docker exec -i claude-arena-postgres psql -U ${DATABASE_USER:-postgres} -d ${DATABASE_NAME:-claude_code_arena}

    log "PostgreSQL restore completed"
}

# Function to restore Redis
restore_redis() {
    local backup_dir="$1"

    log "Restoring Redis data..."

    local redis_backup="$backup_dir/redis_backup.rdb.gz"
    if [ ! -f "$redis_backup" ]; then
        warn "Redis backup not found: $redis_backup. Skipping Redis restore."
        return 0
    fi

    # Start Redis container
    docker-compose up -d redis

    # Wait for Redis to be ready
    log "Waiting for Redis to be ready..."
    sleep 5

    # Copy backup file to container and restore
    gunzip -c "$redis_backup" > "/tmp/redis_restore.rdb"
    docker cp "/tmp/redis_restore.rdb" claude-arena-redis:/data/dump.rdb
    rm -f "/tmp/redis_restore.rdb"

    # Restart Redis to load the restored data
    docker-compose restart redis

    log "Redis restore completed"
}

# Function to restore application data
restore_application_data() {
    local backup_dir="$1"

    log "Restoring application data..."

    # Restore configuration files
    if [ -f "$backup_dir/docker-compose.yml" ]; then
        info "Note: docker-compose.yml found in backup. Current file will be preserved."
        info "You can manually restore it if needed: cp $backup_dir/docker-compose.yml ./"
    fi

    # Restore uploads directory
    if [ -f "$backup_dir/uploads_backup.tar.gz" ]; then
        log "Restoring uploads directory..."
        mkdir -p uploads
        tar -xzf "$backup_dir/uploads_backup.tar.gz" -C ./ 2>/dev/null || true
    fi

    # Restore logs directory
    if [ -f "$backup_dir/logs_backup.tar.gz" ]; then
        log "Restoring logs directory..."
        mkdir -p logs
        tar -xzf "$backup_dir/logs_backup.tar.gz" -C ./ 2>/dev/null || true
    fi

    log "Application data restore completed"
}

# Function to restore Docker volumes
restore_docker_volumes() {
    local backup_dir="$1"

    log "Restoring Docker volumes..."

    # Restore postgres volume
    if [ -f "$backup_dir/postgres_volume.tar.gz" ]; then
        log "Restoring PostgreSQL volume..."
        docker-compose down postgres 2>/dev/null || true
        docker volume rm postgres_data 2>/dev/null || true
        docker volume create postgres_data
        docker run --rm -v postgres_data:/data -v "$backup_dir":/backup alpine tar xzf /backup/postgres_volume.tar.gz -C /data
    fi

    # Restore redis volume
    if [ -f "$backup_dir/redis_volume.tar.gz" ]; then
        log "Restoring Redis volume..."
        docker-compose down redis 2>/dev/null || true
        docker volume rm redis_data 2>/dev/null || true
        docker volume create redis_data
        docker run --rm -v redis_data:/data -v "$backup_dir":/backup alpine tar xzf /backup/redis_volume.tar.gz -C /data
    fi

    # Restore grafana volume
    if [ -f "$backup_dir/grafana_volume.tar.gz" ]; then
        log "Restoring Grafana volume..."
        docker-compose down grafana 2>/dev/null || true
        docker volume rm grafana_data 2>/dev/null || true
        docker volume create grafana_data
        docker run --rm -v grafana_data:/data -v "$backup_dir":/backup alpine tar xzf /backup/grafana_volume.tar.gz -C /data
    fi

    log "Docker volumes restore completed"
}

# Function to start services
start_services() {
    log "Starting Claude Arena services..."

    docker-compose up -d

    log "Services starting up..."
    log "You can monitor the startup process with: docker-compose logs -f"
}

# Function to verify restore
verify_restore() {
    log "Verifying restore..."

    # Check if services are running
    local services_running=true

    if ! docker ps --format 'table {{.Names}}' | grep -q "claude-arena-postgres"; then
        warn "PostgreSQL is not running"
        services_running=false
    fi

    if ! docker ps --format 'table {{.Names}}' | grep -q "claude-arena-redis"; then
        warn "Redis is not running"
        services_running=false
    fi

    # Test database connectivity
    if docker exec claude-arena-postgres pg_isready -U ${DATABASE_USER:-postgres} > /dev/null 2>&1; then
        log "PostgreSQL connectivity verified"
    else
        warn "PostgreSQL connectivity check failed"
        services_running=false
    fi

    # Test Redis connectivity
    if docker exec claude-arena-redis redis-cli ping > /dev/null 2>&1; then
        log "Redis connectivity verified"
    else
        warn "Redis connectivity check failed"
        services_running=false
    fi

    if [ "$services_running" = "true" ]; then
        log "Restore verification completed successfully!"
    else
        warn "Some services may need attention. Check docker-compose logs for details."
    fi
}

# Function to cleanup temporary files
cleanup() {
    log "Cleaning up temporary files..."
    rm -rf "$RESTORE_DIR"
}

# Main restore execution
main() {
    # Parse command line arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            -f|--force)
                FORCE_RESTORE=true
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
                if [ -z "$BACKUP_FILE" ]; then
                    BACKUP_FILE="$1"
                else
                    error "Multiple backup files specified. Use -h for help."
                fi
                shift
                ;;
        esac
    done

    log "Starting Claude Arena restore process"

    # Validate backup file
    validate_backup_file "$BACKUP_FILE"

    # Confirm restore operation
    confirm_restore

    # Extract backup
    extract_backup "$BACKUP_FILE"

    # Display backup information
    display_backup_info "$BACKUP_DIR"

    # Check if Docker is running
    if ! docker info > /dev/null 2>&1; then
        error "Docker is not running"
    fi

    # Check if docker-compose is available
    if ! docker-compose --version > /dev/null 2>&1; then
        error "docker-compose is not available"
    fi

    # Perform restore operations
    stop_services
    restore_docker_volumes "$BACKUP_DIR"
    restore_postgres "$BACKUP_DIR"
    restore_redis "$BACKUP_DIR"
    restore_application_data "$BACKUP_DIR"
    start_services

    # Wait a moment for services to start
    sleep 10

    # Verify restore
    verify_restore

    # Cleanup
    cleanup

    log "Restore process completed successfully!"
    log "Claude Arena infrastructure has been restored from backup."
    log ""
    log "Next steps:"
    log "1. Check service status: docker-compose ps"
    log "2. Monitor logs: docker-compose logs -f"
    log "3. Verify application functionality"
}

# Handle script interruption
trap 'error "Restore process interrupted"' INT TERM

# Run main function
main "$@"