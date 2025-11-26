#!/bin/bash

# Development Server Startup Script for Claude Code Arena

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

# Check if virtual environment exists
check_virtual_env() {
    if [ ! -d "venv" ]; then
        log_error "Virtual environment not found. Please run 'npm run setup' first."
        exit 1
    fi
}

# Activate virtual environment
activate_virtual_env() {
    log_info "Activating virtual environment..."
    source venv/bin/activate
    log_success "Virtual environment activated"
}

# Check environment configuration
check_environment() {
    log_info "Checking environment configuration..."

    if [ ! -f ".env" ]; then
        log_error ".env file not found. Please copy .env.example to .env and configure it."
        exit 1
    fi

    # Load environment variables
    export $(grep -v '^#' .env | xargs)
    log_success "Environment configuration loaded"
}

# Check if required services are running
check_services() {
    log_info "Checking required services..."

    # Check PostgreSQL (optional for development)
    if command -v psql &> /dev/null; then
        if PGPASSWORD=$DATABASE_PASSWORD psql -h $DATABASE_HOST -U $DATABASE_USER -d $DATABASE_NAME -c '\q' 2>/dev/null; then
            log_success "PostgreSQL connection verified"
        else
            log_warning "PostgreSQL is not accessible. Using SQLite for development."
            export DATABASE_URL="sqlite:///./dev.db"
        fi
    else
        log_warning "PostgreSQL client not found. Using SQLite for development."
        export DATABASE_URL="sqlite:///./dev.db"
    fi

    # Check Redis (optional for development)
    if command -v redis-cli &> /dev/null; then
        if redis-cli ping &> /dev/null; then
            log_success "Redis connection verified"
        else
            log_warning "Redis is not running. Some features may not work."
        fi
    else
        log_warning "Redis client not found. Some features may not work."
    fi
}

# Create necessary directories
create_directories() {
    log_info "Creating necessary directories..."

    mkdir -p logs uploads temp
    log_success "Directories created"
}

# Start development servers
start_servers() {
    log_info "Starting Claude Code Arena development servers..."
    echo ""

    # Start FastAPI server
    log_info "Starting FastAPI server..."
    echo "FastAPI server will be available at: http://localhost:8000"
    echo "API documentation will be available at: http://localhost:8000/docs"
    echo ""

    # Start the server
    python3 -m uvicorn src.main:app \
        --host=${HOST:-0.0.0.0} \
        --port=${PORT:-8000} \
        --reload \
        --log-level info
}

# Main execution
main() {
    echo "========================================"
    echo "  Claude Code Arena Development"
    echo "========================================"
    echo ""

    # Parse command line arguments
    SERVER_ONLY=false
    MONITOR=false

    while [[ $# -gt 0 ]]; do
        case $1 in
            --server-only)
                SERVER_ONLY=true
                shift
                ;;
            --with-monitor)
                MONITOR=true
                shift
                ;;
            -h|--help)
                echo "Usage: $0 [OPTIONS]"
                echo "Options:"
                echo "  --server-only    Start only the API server (no monitoring)"
                echo "  --with-monitor  Start server with development monitor"
                echo "  -h, --help       Show this help message"
                exit 0
                ;;
            *)
                log_error "Unknown option: $1"
                exit 1
                ;;
        esac
    done

    check_virtual_env
    activate_virtual_env
    check_environment
    check_services
    create_directories

    if [ "$MONITOR" = true ]; then
        # Start monitor in background
        log_info "Starting development monitor in background..."
        node scripts/monitor.js &
        MONITOR_PID=$!
        echo "Monitor PID: $MONITOR_PID"
        trap "kill $MONITOR_PID 2>/dev/null || true" EXIT
    fi

    start_servers
}

# Handle interrupt signals gracefully
trap 'echo ""; log_info "Shutting down..."; exit 0' INT TERM

# Run main function
main "$@"