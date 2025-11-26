#!/bin/bash

# Environment Validation Script for Claude Code Arena

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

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

# Validation results
VALIDATION_ERRORS=0
VALIDATION_WARNINGS=0

# Add error
add_error() {
    ((VALIDATION_ERRORS++))
    log_error "❌ $1"
}

# Add warning
add_warning() {
    ((VALIDATION_WARNINGS++))
    log_warning "⚠️  $1"
}

# Add success
add_success() {
    log_success "✅ $1"
}

# Check environment file
check_env_file() {
    log_info "Checking environment file..."

    if [ ! -f ".env" ]; then
        add_error ".env file not found"
        return 1
    fi

    if [ ! -r ".env" ]; then
        add_error ".env file is not readable"
        return 1
    fi

    add_success ".env file exists and readable"

    # Check for required environment variables
    local required_vars=(
        "APP_NAME"
        "APP_VERSION"
        "SECRET_KEY"
        "DATABASE_URL"
    )

    local missing_vars=()
    for var in "${required_vars[@]}"; do
        if ! grep -q "^${var}=" .env; then
            missing_vars+=("$var")
        fi
    done

    if [ ${#missing_vars[@]} -gt 0 ]; then
        add_error "Missing required environment variables: ${missing_vars[*]}"
        return 1
    fi

    add_success "All required environment variables are set"
}

# Check database configuration
check_database_config() {
    log_info "Checking database configuration..."

    # Load environment variables
    if [ -f ".env" ]; then
        export $(grep -v '^#' .env | xargs)
    fi

    local db_url="${DATABASE_URL:-}"

    if [ -z "$db_url" ]; then
        add_error "DATABASE_URL is not set"
        return 1
    fi

    # Validate database URL format
    if [[ "$db_url" =~ ^(postgresql|mysql|sqlite)://.+ ]]; then
        add_success "DATABASE_URL format is valid"
    else
        add_error "DATABASE_URL has invalid format"
        return 1
    fi

    # Extract database type
    local db_type=$(echo "$db_url" | cut -d':' -f1)

    case $db_type in
        "postgresql")
            check_postgres_config
            ;;
        "mysql")
            add_warning "MySQL detected (PostgreSQL recommended for production)"
            ;;
        "sqlite")
            add_warning "SQLite detected (suitable for development only)"
            ;;
        *)
            add_error "Unsupported database type: $db_type"
            return 1
            ;;
    esac
}

# Check PostgreSQL configuration
check_postgres_config() {
    log_info "Checking PostgreSQL configuration..."

    # Extract PostgreSQL connection details
    if [[ "$DATABASE_URL" =~ postgresql://([^:]+):([^@]+)@([^:]+):([0-9]+)/(.+) ]]; then
        local db_user="${BASH_REMATCH[1]}"
        local db_host="${BASH_REMATCH[3]}"
        local db_port="${BASH_REMATCH[4]}"
        local db_name="${BASH_REMATCH[5]}"

        log_info "PostgreSQL configuration:"
        log_info "  Host: $db_host"
        log_info "  Port: $db_port"
        log_info "  Database: $db_name"

        # Optional: Test connection
        if command -v psql &> /dev/null; then
            if PGPASSWORD=$DATABASE_PASSWORD psql -h "$db_host" -U "$db_user" -d "$db_name" -c '\q' 2>/dev/null; then
                add_success "PostgreSQL connection test passed"
            else
                add_warning "PostgreSQL connection test failed (server may be down)"
            fi
        else
            add_warning "PostgreSQL client not available for connection test"
        fi
    else
        add_warning "Could not parse PostgreSQL connection details"
    fi
}

# Check Redis configuration
check_redis_config() {
    log_info "Checking Redis configuration..."

    local redis_url="${REDIS_URL:-redis://localhost:6379/0}"

    # Validate Redis URL format
    if [[ "$redis_url" =~ ^(redis|rediss)://.+ ]]; then
        add_success "Redis URL format is valid"
    else
        add_error "Redis URL has invalid format"
        return 1
    fi

    # Extract Redis connection details
    if [[ "$redis_url" =~ redis://([^@]*)@?([^:]+):?([0-9]+)/?([0-9]+) ]]; then
        local redis_host="${BASH_REMATCH[2]}"
        local redis_port="${BASH_REMATCH[3]}"
        local redis_db="${BASH_REMATCH[4]:-0}"

        log_info "Redis configuration:"
        log_info "  Host: $redis_host"
        log_info "  Port: $redis_port"
        log_info "  Database: $redis_db"

        # Optional: Test connection
        if command -v redis-cli &> /dev/null; then
            if redis-cli -h "$redis_host" -p "$redis_port" ping &>/dev/null; then
                add_success "Redis connection test passed"
            else
                add_warning "Redis connection test failed (server may be down)"
            fi
        else
            add_warning "Redis client not available for connection test"
        fi
    else
        add_warning "Could not parse Redis connection details"
    fi
}

# Check application configuration
check_app_config() {
    log_info "Checking application configuration..."

    # Load environment variables
    if [ -f ".env" ]; then
        export $(grep -v '^#' .env | xargs)
    fi

    # Check required app settings
    local app_name="${APP_NAME:-}"
    local app_version="${APP_VERSION:-}"
    local secret_key="${SECRET_KEY:-}"

    if [ -z "$app_name" ]; then
        add_error "APP_NAME is not set"
    else
        add_success "APP_NAME is set: $app_name"
    fi

    if [ -z "$app_version" ]; then
        add_error "APP_VERSION is not set"
    else
        add_success "APP_VERSION is set: $app_version"
    fi

    if [ -z "$secret_key" ]; then
        add_error "SECRET_KEY is not set"
    else
        local key_length=${#secret_key}
        if [ $key_length -lt 32 ]; then
            add_error "SECRET_KEY is too short (minimum 32 characters)"
        else
            add_success "SECRET_KEY length is adequate ($key_length characters)"
        fi
    fi

    # Check optional settings
    local debug="${DEBUG:-false}"
    local host="${HOST:-0.0.0.0}"
    local port="${PORT:-8000}"

    log_info "Application configuration:"
    log_info "  Debug mode: $debug"
    log_info "  Host: $host"
    log_info "  Port: $port"
    log_info "  Environment: ${ENVIRONMENT:-development}"
}

# Check file permissions
check_file_permissions() {
    log_info "Checking file permissions..."

    # Check script permissions
    local scripts=("scripts/dev-setup.sh" "scripts/start-dev.sh" "scripts/validate-env.sh")
    local permission_issues=()

    for script in "${scripts[@]}"; do
        if [ -f "$script" ]; then
            if [ -x "$script" ]; then
                add_success "$script is executable"
            else
                permission_issues+=("$script")
            fi
        else
            permission_issues+=("$script (not found)")
        fi
    done

    if [ ${#permission_issues[@]} -gt 0 ]; then
        log_warning "Files with permission issues: ${permission_issues[*]}"
        log_info "Run 'chmod +x scripts/*.sh' to fix"
    fi
}

# Check directories
check_directories() {
    log_info "Checking directory structure..."

    local required_dirs=("src" "tests" "scripts" "logs" "uploads" ".vscode")
    local missing_dirs=()

    for dir in "${required_dirs[@]}"; do
        if [ -d "$dir" ]; then
            add_success "Directory exists: $dir"
        else
            missing_dirs+=("$dir")
        fi
    done

    if [ ${#missing_dirs[@]} -gt 0 ]; then
        add_warning "Missing directories: ${missing_dirs[*]}"
        log_info "Run 'mkdir -p ${missing_dirs[*]}' to create them"
    fi
}

# Check dependencies
check_dependencies() {
    log_info "Checking dependencies..."

    # Check Node.js and npm
    if command -v node &> /dev/null; then
        local node_version=$(node --version)
        add_success "Node.js is available: $node_version"
    else
        add_error "Node.js is not installed"
    fi

    if command -v npm &> /dev/null; then
        local npm_version=$(npm --version)
        add_success "npm is available: $npm_version"
    else
        add_error "npm is not installed"
    fi

    # Check Python and pip
    if command -v python3 &> /dev/null; then
        local python_version=$(python3 --version)
        add_success "Python is available: $python_version"
    else
        add_error "Python 3 is not installed"
    fi

    if command -v pip3 &> /dev/null; then
        local pip_version=$(pip3 --version)
        add_success "pip is available: $pip_version"
    else
        add_error "pip3 is not installed"
    fi

    # Check virtual environment
    if [ -d "venv" ]; then
        add_success "Virtual environment exists"
    else
        add_warning "Virtual environment not found (run 'python3 -m venv venv')"
    fi
}

# Main validation function
main() {
    echo "========================================"
    echo "  Environment Validation"
    echo "========================================"
    echo ""

    check_dependencies
    check_env_file
    check_file_permissions
    check_directories
    check_app_config
    check_database_config
    check_redis_config

    echo ""
    echo "========================================"
    if [ $VALIDATION_ERRORS -eq 0 ]; then
        log_success "🎉 All validation checks passed!"
        echo "========================================"
        exit 0
    else
        log_error "❌ Validation failed with $VALIDATION_ERRORS error(s) and $VALIDATION_WARNINGS warning(s)"
        echo "========================================"
        exit 1
    fi
}

# Run main function
main "$@"