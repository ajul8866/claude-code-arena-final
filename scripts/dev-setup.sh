#!/bin/bash

# Development Environment Setup Script for Claude Code Arena

set -e  # Exit on any error

echo "🚀 Setting up Claude Code Arena Development Environment..."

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

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."

    # Check Node.js
    if ! command -v node &> /dev/null; then
        log_error "Node.js is not installed. Please install Node.js 18+."
        exit 1
    fi

    local node_version=$(node --version | cut -d'v' -f2)
    log_info "Found Node.js version: $node_version"

    # Check Python
    if ! command -v python3 &> /dev/null; then
        log_error "Python 3 is not installed. Please install Python 3.8+."
        exit 1
    fi

    local python_version=$(python3 --version | cut -d' ' -f2)
    log_info "Found Python version: $python_version"

    # Check npm
    if ! command -v npm &> /dev/null; then
        log_error "npm is not installed."
        exit 1
    fi

    # Check pip
    if ! command -v pip3 &> /dev/null; then
        log_error "pip3 is not installed."
        exit 1
    fi

    log_success "All prerequisites are satisfied!"
}

# Create virtual environment
create_virtual_env() {
    log_info "Creating Python virtual environment..."

    if [ -d "venv" ]; then
        log_warning "Virtual environment already exists. Skipping creation."
    else
        python3 -m venv venv
        log_success "Virtual environment created!"
    fi

    # Activate virtual environment
    source venv/bin/activate
    log_info "Virtual environment activated"
}

# Install dependencies
install_dependencies() {
    log_info "Installing dependencies..."

    # Install Node.js dependencies
    log_info "Installing Node.js dependencies..."
    npm install

    if [ $? -eq 0 ]; then
        log_success "Node.js dependencies installed!"
    else
        log_error "Failed to install Node.js dependencies"
        exit 1
    fi

    # Install Python dependencies
    log_info "Installing Python dependencies..."
    pip3 install --upgrade pip
    pip3 install -r requirements.txt

    if [ $? -eq 0 ]; then
        log_success "Python dependencies installed!"
    else
        log_error "Failed to install Python dependencies"
        exit 1
    fi
}

# Create environment configuration
setup_environment() {
    log_info "Setting up environment configuration..."

    if [ ! -f ".env" ]; then
        if [ -f ".env.example" ]; then
            cp .env.example .env
            log_success "Created .env file from .env.example"
            log_warning "Please review and update .env file with your configuration!"
        else
            log_error ".env.example file not found!"
            exit 1
        fi
    else
        log_warning ".env file already exists. Skipping creation."
    fi

    # Create logs directory
    mkdir -p logs
    log_success "Created logs directory"

    # Create uploads directory
    mkdir -p uploads
    log_success "Created uploads directory"
}

# Validate installation
validate_installation() {
    log_info "Validating installation..."

    # Test Python imports
    log_info "Testing Python imports..."
    python3 -c "
import sys
sys.path.insert(0, 'src')
try:
    from config.logging import setup_logging
    from config.database import db_config
    print('✅ Python imports successful!')
except ImportError as e:
    print(f'❌ Import error: {e}')
    sys.exit(1)
"

    if [ $? -eq 0 ]; then
        log_success "Python validation passed!"
    else
        log_error "Python validation failed"
        exit 1
    fi

    # Check if scripts are executable
    chmod +x scripts/*.sh
    log_success "Made scripts executable"

    # Validate package.json
    if node -e "try { JSON.parse(require('fs').readFileSync('package.json', 'utf8')); console.log('✅ package.json is valid!'); } catch(e) { console.log('❌ package.json is invalid:'); process.exit(1); }"; then
        log_success "package.json validation passed!"
    else
        log_error "package.json validation failed"
        exit 1
    fi
}

# Setup pre-commit hooks
setup_pre_commit() {
    log_info "Setting up pre-commit hooks..."

    # Check if pre-commit is installed
    if ! command -v pre-commit &> /dev/null; then
        log_warning "pre-commit not found. Installing with pip..."
        pip3 install pre-commit
    fi

    # Install pre-commit hooks
    if [ -f ".pre-commit-config.yaml" ] || [ -f ".pre-commit-config.yml" ]; then
        pre-commit install
        log_success "Pre-commit hooks installed!"
    else
        log_warning "No .pre-commit-config file found. Skipping pre-commit setup."
    fi
}

# Display development commands
show_dev_commands() {
    log_info "Development commands:"
    echo ""
    echo "🔧 Development Server:"
    echo "  npm run dev          - Start development servers"
    echo "  npm run dev:api      - Start FastAPI server only"
    echo ""
    echo "🧪 Testing:"
    echo "  npm test            - Run all tests"
    echo "  npm run test:unit   - Run unit tests only"
    echo "  npm run test:integration - Run integration tests only"
    echo "  npm run test:coverage - Run tests with coverage"
    echo ""
    echo "📝 Code Quality:"
    echo "  npm run lint         - Run linting checks"
    echo "  npm run format       - Format code"
    echo "  npm run typecheck   - Type checking with mypy"
    echo "  npm run security     - Security scan"
    echo ""
    echo "🏗️ Build:"
    echo "  npm run build        - Build for production"
    echo "  npm run clean        - Clean build artifacts"
    echo ""
    echo "🐳 Docker:"
    echo "  npm run docker:build - Build Docker image"
    echo "  npm run docker:run   - Run with Docker Compose"
    echo "  npm run docker:stop - Stop Docker containers"
    echo ""
    echo "📊 Monitoring:"
    echo "  node scripts/monitor.js - Development monitor"
    echo ""
}

# Main execution
main() {
    echo "========================================"
    echo "  Claude Code Arena Setup Script"
    echo "========================================"
    echo ""

    check_prerequisites
    create_virtual_env
    install_dependencies
    setup_environment
    validate_installation
    setup_pre_commit
    show_dev_commands

    echo ""
    echo "========================================"
    log_success "🎉 Development environment setup completed!"
    echo "========================================"
    echo ""
    log_info "Next steps:"
    echo "1. Review and update .env file with your configuration"
    echo "2. Run 'npm run dev' to start the development server"
    echo "3. Visit http://localhost:8000/docs for API documentation"
    echo "4. Happy coding! 🚀"
}

# Run main function
main "$@"