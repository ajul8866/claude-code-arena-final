#!/bin/bash

# Database migration script for Claude Arena
# This script handles database migrations and schema updates

set -e

# Configuration
DATABASE_URL="${DATABASE_URL:-postgresql://postgres:postgres@localhost:5432/claude_code_arena}"
MIGRATION_DIR="${MIGRATION_DIR:-migrations}"
BACKUP_MIGRATION="${BACKUP_MIGRATION:-true}"
DRY_RUN="${DRY_RUN:-false}"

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
    echo "Usage: $0 [command] [options]"
    echo ""
    echo "Commands:"
    echo "  init                 Initialize migration system"
    echo "  migrate              Run pending migrations"
    echo "  rollback VERSION     Rollback to specific version"
    echo "  status               Show migration status"
    echo "  create NAME          Create new migration"
    echo "  backup               Backup database before migration"
    echo ""
    echo "Options:"
    echo "  --dry-run            Show what would be done without executing"
    echo "  --no-backup          Skip database backup"
    echo "  --url URL            Custom database URL"
    echo "  -h, --help           Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 init"
    echo "  $0 migrate"
    echo "  $0 create add_user_table"
    echo "  $0 rollback 001"
}

# Function to check database connectivity
check_database_connectivity() {
    log "Checking database connectivity..."

    # Extract connection details from DATABASE_URL
    if [[ "$DATABASE_URL" =~ postgresql://([^:]+):([^@]+)@([^:]+):([0-9]+)/(.+) ]]; then
        local user="${BASH_REMATCH[1]}"
        local password="${BASH_REMATCH[2]}"
        local host="${BASH_REMATCH[3]}"
        local port="${BASH_REMATCH[4]}"
        local database="${BASH_REMATCH[5]}"
    else
        error "Invalid DATABASE_URL format: $DATABASE_URL"
    fi

    # Test connection
    if PGPASSWORD="$password" psql -h "$host" -p "$port" -U "$user" -d "$database" -c "SELECT 1;" > /dev/null 2>&1; then
        log "Database connectivity verified"
    else
        error "Cannot connect to database: $DATABASE_URL"
    fi
}

# Function to create migration table
create_migration_table() {
    log "Creating migration table..."

    local sql="
    CREATE TABLE IF NOT EXISTS schema_migrations (
        version VARCHAR(255) PRIMARY KEY,
        applied_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        description TEXT
    );
    "

    if [ "$DRY_RUN" = "true" ]; then
        info "DRY RUN: Would create migration table"
        return 0
    fi

    echo "$sql" | psql "$DATABASE_URL"
    log "Migration table created or verified"
}

# Function to initialize migration system
initialize_migrations() {
    log "Initializing migration system..."

    # Create migrations directory structure
    mkdir -p "$MIGRATION_DIR/versions"

    # Create migration table
    create_migration_table

    # Create example migration
    local timestamp=$(date +%Y%m%d_%H%M%S)
    local example_file="$MIGRATION_DIR/versions/001_initial_schema_${timestamp}.sql"

    cat > "$example_file" << 'EOF'
-- Initial schema migration for Claude Arena
-- This migration creates the basic database structure

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Users table
CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    username VARCHAR(50) UNIQUE NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    is_active BOOLEAN DEFAULT true,
    is_admin BOOLEAN DEFAULT false
);

-- Create indexes
CREATE INDEX IF NOT EXISTS idx_users_username ON users(username);
CREATE INDEX IF NOT EXISTS idx_users_email ON users(email);
CREATE INDEX IF NOT EXISTS idx_users_created_at ON users(created_at);

-- Sessions table for authentication
CREATE TABLE IF NOT EXISTS sessions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    session_token VARCHAR(255) UNIQUE NOT NULL,
    expires_at TIMESTAMP NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Create indexes for sessions
CREATE INDEX IF NOT EXISTS idx_sessions_user_id ON sessions(user_id);
CREATE INDEX IF NOT EXISTS idx_sessions_token ON sessions(session_token);
CREATE INDEX IF NOT EXISTS idx_sessions_expires_at ON sessions(expires_at);

-- Audit log table
CREATE TABLE IF NOT EXISTS audit_log (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES users(id) ON DELETE SET NULL,
    action VARCHAR(100) NOT NULL,
    resource_type VARCHAR(50) NOT NULL,
    resource_id UUID,
    old_values JSONB,
    new_values JSONB,
    ip_address INET,
    user_agent TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Create indexes for audit log
CREATE INDEX IF NOT EXISTS idx_audit_log_user_id ON audit_log(user_id);
CREATE INDEX IF NOT EXISTS idx_audit_log_action ON audit_log(action);
CREATE INDEX IF NOT EXISTS idx_audit_log_resource ON audit_log(resource_type, resource_id);
CREATE INDEX IF NOT EXISTS idx_audit_log_created_at ON audit_log(created_at);

-- Update updated_at trigger function (if it doesn't exist)
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Create trigger for users table
DROP TRIGGER IF EXISTS update_users_updated_at ON users;
CREATE TRIGGER update_users_updated_at
    BEFORE UPDATE ON users
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();
EOF

    log "Migration system initialized"
    log "Example migration created: $example_file"
}

# Function to get applied migrations
get_applied_migrations() {
    psql "$DATABASE_URL" -t -c "SELECT version FROM schema_migrations ORDER BY applied_at;" 2>/dev/null | grep -v '^$' || true
}

# Function to get pending migrations
get_pending_migrations() {
    local applied_migrations=$(get_applied_migrations)

    # List all migration files
    for migration_file in "$MIGRATION_DIR/versions"/*.sql; do
        if [ -f "$migration_file" ]; then
            local filename=$(basename "$migration_file")
            local version=$(echo "$filename" | cut -d'_' -f1)

            # Check if this version is already applied
            if ! echo "$applied_migrations" | grep -q "^$version$"; then
                echo "$migration_file"
            fi
        fi
    done | sort
}

# Function to run migrations
run_migrations() {
    log "Running database migrations..."

    if [ "$BACKUP_MIGRATION" = "true" ] && [ "$DRY_RUN" != "true" ]; then
        backup_database
    fi

    local pending_migrations=$(get_pending_migrations)

    if [ -z "$pending_migrations" ]; then
        log "No pending migrations to run"
        return 0
    fi

    log "Found pending migrations:"
    echo "$pending_migrations"
    echo ""

    local migration_count=$(echo "$pending_migrations" | wc -l)
    log "Running $migration_count migration(s)..."

    for migration_file in $pending_migrations; do
        run_single_migration "$migration_file"
    done

    log "All migrations completed successfully"
}

# Function to run a single migration
run_single_migration() {
    local migration_file="$1"
    local filename=$(basename "$migration_file")
    local version=$(echo "$filename" | cut -d'_' -f1)
    local description=$(echo "$filename" | sed 's/^[0-9]*_//' | sed 's/_[0-9]*\.sql$//')

    log "Running migration: $filename"

    if [ "$DRY_RUN" = "true" ]; then
        info "DRY RUN: Would apply migration $version - $description"
        return 0
    fi

    # Read and execute migration SQL
    local migration_sql=$(cat "$migration_file")

    # Start transaction
    psql "$DATABASE_URL" -c "BEGIN;" || exit 1

    # Execute migration
    if echo "$migration_sql" | psql "$DATABASE_URL"; then
        # Record migration
        psql "$DATABASE_URL" -c "INSERT INTO schema_migrations (version, description) VALUES ('$version', '$description');" || exit 1
        psql "$DATABASE_URL" -c "COMMIT;" || exit 1
        log "✓ Migration $version applied successfully"
    else
        psql "$DATABASE_URL" -c "ROLLBACK;" || true
        error "✗ Migration $version failed"
    fi
}

# Function to backup database
backup_database() {
    log "Creating database backup..."

    local backup_file="backups/pre_migration_backup_$(date +%Y%m%d_%H%M%S).sql"
    mkdir -p backups

    if pg_dump "$DATABASE_URL" > "$backup_file"; then
        log "Database backup created: $backup_file"
        gzip "$backup_file"
        log "Database backup compressed: $backup_file.gz"
    else
        error "Failed to create database backup"
    fi
}

# Function to show migration status
show_migration_status() {
    log "Migration status:"

    local applied_migrations=$(get_applied_migrations)
    local pending_migrations=$(get_pending_migrations)

    echo ""
    echo "Applied migrations:"
    if [ -n "$applied_migrations" ]; then
        echo "$applied_migrations" | while read version; do
            local applied_at=$(psql "$DATABASE_URL" -t -c "SELECT applied_at FROM schema_migrations WHERE version='$version';" | tr -d ' ')
            echo "  ✓ $version (applied at $applied_at)"
        done
    else
        echo "  (none)"
    fi

    echo ""
    echo "Pending migrations:"
    if [ -n "$pending_migrations" ]; then
        echo "$pending_migrations" | while read migration_file; do
            local filename=$(basename "$migration_file")
            echo "  ○ $filename"
        done
    else
        echo "  (none)"
    fi
    echo ""
}

# Function to create new migration
create_migration() {
    local migration_name="$1"

    if [ -z "$migration_name" ]; then
        error "Migration name is required"
    fi

    # Generate version number
    local last_version=$(ls "$MIGRATION_DIR/versions" 2>/dev/null | cut -d'_' -f1 | sort -n | tail -1 || echo "0")
    local next_version=$((10#$last_version + 1))
    local version=$(printf "%03d" $next_version)

    local timestamp=$(date +%Y%m%d_%H%M%S)
    local migration_file="$MIGRATION_DIR/versions/${version}_${migration_name}_${timestamp}.sql"

    cat > "$migration_file" << EOF
-- Migration: ${migration_name}
-- Version: ${version}
-- Created: $(date)

-- Add your migration SQL here

-- Example:
-- ALTER TABLE users ADD COLUMN profile_text TEXT;

EOF

    log "New migration created: $migration_file"
    log "Edit this file to add your migration SQL"
}

# Function to rollback migration
rollback_migration() {
    local target_version="$1"

    if [ -z "$target_version" ]; then
        error "Target version is required for rollback"
    fi

    log "Rolling back to version $target_version..."

    if [ "$DRY_RUN" = "true" ]; then
        info "DRY RUN: Would rollback to version $target_version"
        return 0
    fi

    # Get migrations to rollback (applied after target version)
    local migrations_to_rollback=$(psql "$DATABASE_URL" -t -c "SELECT version FROM schema_migrations WHERE version > '$target_version' ORDER BY applied_at DESC;" | grep -v '^$')

    if [ -z "$migrations_to_rollback" ]; then
        log "No migrations to rollback"
        return 0
    fi

    warn "Rolling back the following migrations:"
    echo "$migrations_to_rollback"

    # Create backup before rollback
    if [ "$BACKUP_MIGRATION" = "true" ]; then
        backup_database
    fi

    # Remove migration records
    for version in $migrations_to_rollback; do
        log "Removing migration record: $version"
        psql "$DATABASE_URL" -c "DELETE FROM schema_migrations WHERE version = '$version';"
    done

    warn "Rollback completed. Note: This only removes migration records."
    warn "Manual intervention may be required to revert schema changes."
}

# Main execution
main() {
    # Parse command line arguments
    local command=""

    while [[ $# -gt 0 ]]; do
        case $1 in
            --dry-run)
                DRY_RUN="true"
                shift
                ;;
            --no-backup)
                BACKUP_MIGRATION="false"
                shift
                ;;
            --url)
                DATABASE_URL="$2"
                shift 2
                ;;
            -h|--help)
                usage
                exit 0
                ;;
            init|migrate|rollback|status|create|backup)
                if [ -z "$command" ]; then
                    command="$1"
                else
                    error "Multiple commands specified. Use -h for help."
                fi
                shift
                ;;
            *)
                if [ -n "$command" ] && [ "$command" = "create" ] && [ -z "$migration_name" ]; then
                    migration_name="$1"
                    shift
                elif [ -n "$command" ] && [ "$command" = "rollback" ] && [ -z "$target_version" ]; then
                    target_version="$1"
                    shift
                else
                    error "Unknown option: $1. Use -h for help."
                fi
                ;;
        esac
    done

    if [ -z "$command" ]; then
        error "Command is required. Use -h for help."
    fi

    log "Claude Arena Migration Tool"
    info "Database: $DATABASE_URL"
    info "Command: $command"

    if [ "$DRY_RUN" = "true" ]; then
        warn "DRY RUN MODE - No changes will be made"
    fi

    # Check prerequisites
    check_database_connectivity

    # Execute command
    case $command in
        init)
            initialize_migrations
            ;;
        migrate)
            run_migrations
            ;;
        rollback)
            rollback_migration "$target_version"
            ;;
        status)
            show_migration_status
            ;;
        create)
            create_migration "$migration_name"
            ;;
        backup)
            backup_database
            ;;
        *)
            error "Unknown command: $command"
            ;;
    esac

    if [ "$DRY_RUN" != "true" ]; then
        log "Migration operation completed successfully!"
    else
        log "DRY RUN completed successfully!"
    fi
}

# Handle script interruption
trap 'error "Migration operation interrupted"' INT TERM

# Run main function
main "$@"