#!/bin/bash

# Backup script for Claude Arena infrastructure
# This script creates backups of PostgreSQL database, Redis data, and application files

set -e

# Configuration
BACKUP_DIR="${BACKUP_DIR:-/backups}"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_NAME="claude_arena_backup_${TIMESTAMP}"
RETENTION_DAYS=${BACKUP_RETENTION_DAYS:-7}

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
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

# Create backup directory
mkdir -p "${BACKUP_DIR}/${BACKUP_NAME}"

log "Starting backup process: ${BACKUP_NAME}"

# Function to backup PostgreSQL
backup_postgres() {
    log "Backing up PostgreSQL database..."

    if ! docker ps --format 'table {{.Names}}' | grep -q "claude-arena-postgres"; then
        error "PostgreSQL container is not running"
    fi

    # Create database backup
    docker exec claude-arena-postgres pg_dump -U ${DATABASE_USER:-postgres} ${DATABASE_NAME:-claude_code_arena} | gzip > "${BACKUP_DIR}/${BACKUP_NAME}/postgres_backup.sql.gz"

    # Backup PostgreSQL configuration
    docker exec claude-arena-postgres cat /var/lib/postgresql/data/postgresql.conf > "${BACKUP_DIR}/${BACKUP_NAME}/postgresql.conf" 2>/dev/null || true

    log "PostgreSQL backup completed"
}

# Function to backup Redis
backup_redis() {
    log "Backing up Redis data..."

    if ! docker ps --format 'table {{.Names}}' | grep -q "claude-arena-redis"; then
        error "Redis container is not running"
    fi

    # Create Redis backup
    docker exec claude-arena-redis redis-cli --rdb /tmp/dump.rdb
    docker cp claude-arena-redis:/tmp/dump.rdb "${BACKUP_DIR}/${BACKUP_NAME}/redis_backup.rdb"
    gzip "${BACKUP_DIR}/${BACKUP_NAME}/redis_backup.rdb"

    log "Redis backup completed"
}

# Function to backup application data
backup_application_data() {
    log "Backing up application data..."

    # Backup uploads directory if it exists
    if [ -d "uploads" ]; then
        tar -czf "${BACKUP_DIR}/${BACKUP_NAME}/uploads_backup.tar.gz" uploads/
    fi

    # Backup logs directory if it exists
    if [ -d "logs" ]; then
        tar -czf "${BACKUP_DIR}/${BACKUP_NAME}/logs_backup.tar.gz" logs/
    fi

    # Backup configuration files
    cp docker-compose.yml "${BACKUP_DIR}/${BACKUP_NAME}/"
    cp .env* "${BACKUP_DIR}/${BACKUP_NAME}/" 2>/dev/null || true

    log "Application data backup completed"
}

# Function to backup Docker volumes
backup_docker_volumes() {
    log "Backing up Docker volumes..."

    # Backup postgres volume
    docker run --rm -v postgres_data:/data -v "${BACKUP_DIR}/${BACKUP_NAME}":/backup alpine tar czf /backup/postgres_volume.tar.gz -C /data .

    # Backup redis volume
    docker run --rm -v redis_data:/data -v "${BACKUP_DIR}/${BACKUP_NAME}":/backup alpine tar czf /backup/redis_volume.tar.gz -C /data .

    # Backup grafana volume if it exists
    if docker volume ls | grep -q "grafana_data"; then
        docker run --rm -v grafana_data:/data -v "${BACKUP_DIR}/${BACKUP_NAME}":/backup alpine tar czf /backup/grafana_volume.tar.gz -C /data .
    fi

    log "Docker volumes backup completed"
}

# Function to create backup manifest
create_manifest() {
    log "Creating backup manifest..."

    cat > "${BACKUP_DIR}/${BACKUP_NAME}/manifest.json" << EOF
{
  "backup_name": "${BACKUP_NAME}",
  "timestamp": "$(date -Iseconds)",
  "version": "1.0",
  "components": {
    "postgres": {
      "files": ["postgres_backup.sql.gz", "postgresql.conf"],
      "database": "${DATABASE_NAME:-claude_code_arena}",
      "user": "${DATABASE_USER:-postgres}"
    },
    "redis": {
      "files": ["redis_backup.rdb.gz"]
    },
    "application": {
      "files": ["docker-compose.yml", "uploads_backup.tar.gz", "logs_backup.tar.gz"]
    },
    "volumes": {
      "files": ["postgres_volume.tar.gz", "redis_volume.tar.gz", "grafana_volume.tar.gz"]
    }
  }
}
EOF
}

# Function to cleanup old backups
cleanup_old_backups() {
    log "Cleaning up backups older than ${RETENTION_DAYS} days..."

    find "${BACKUP_DIR}" -type d -name "claude_arena_backup_*" -mtime +${RETENTION_DAYS} -exec rm -rf {} \;

    log "Old backups cleanup completed"
}

# Function to verify backup integrity
verify_backup() {
    log "Verifying backup integrity..."

    # Check if all expected files exist and are not empty
    local failed=false

    for file in "postgres_backup.sql.gz" "redis_backup.rdb.gz" "manifest.json" "docker-compose.yml"; do
        if [ ! -s "${BACKUP_DIR}/${BACKUP_NAME}/${file}" ]; then
            error "Backup verification failed: ${file} is missing or empty"
            failed=true
        fi
    done

    if [ "$failed" = true ]; then
        error "Backup integrity verification failed"
    fi

    # Test PostgreSQL backup decompression
    if ! gzip -t "${BACKUP_DIR}/${BACKUP_NAME}/postgres_backup.sql.gz"; then
        error "PostgreSQL backup file is corrupted"
    fi

    log "Backup integrity verification completed"
}

# Function to create backup archive
create_backup_archive() {
    log "Creating backup archive..."

    cd "${BACKUP_DIR}"
    tar -czf "${BACKUP_NAME}.tar.gz" "${BACKUP_NAME}/"

    # Create checksum
    sha256sum "${BACKUP_NAME}.tar.gz" > "${BACKUP_NAME}.tar.gz.sha256"

    log "Backup archive created: ${BACKUP_DIR}/${BACKUP_NAME}.tar.gz"
}

# Main backup execution
main() {
    log "Starting Claude Arena backup process"

    # Check if Docker is running
    if ! docker info > /dev/null 2>&1; then
        error "Docker is not running"
    fi

    # Check if docker-compose is available
    if ! docker-compose --version > /dev/null 2>&1; then
        error "docker-compose is not available"
    fi

    # Create backup
    backup_postgres
    backup_redis
    backup_application_data
    backup_docker_volumes
    create_manifest
    verify_backup
    create_backup_archive
    cleanup_old_backups

    log "Backup process completed successfully!"
    log "Backup location: ${BACKUP_DIR}/${BACKUP_NAME}.tar.gz"
    log "Checksum: ${BACKUP_DIR}/${BACKUP_NAME}.tar.gz.sha256"

    # Display backup size
    local backup_size=$(du -h "${BACKUP_DIR}/${BACKUP_NAME}.tar.gz" | cut -f1)
    log "Backup size: ${backup_size}"
}

# Handle script interruption
trap 'error "Backup process interrupted"' INT TERM

# Run main function
main "$@"