#!/bin/bash
# Production Docker Build Script
# This script builds production Docker images with security scanning and optimization

set -euo pipefail

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
IMAGE_NAME="${DOCKER_REGISTRY:-ghcr.io/claude-code-arena}/app"
VERSION="${VERSION:-$(git describe --tags --always --dirty 2>/dev/null || echo 'latest')}"
REGISTRY="${DOCKER_REGISTRY:-ghcr.io}"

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
    log_error "Build failed on line $1"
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

    # Check if Docker is running
    if ! docker info &> /dev/null; then
        log_error "Docker daemon is not running"
        exit 1
    fi

    # Check if docker-compose is available
    if ! command -v docker-compose &> /dev/null && ! docker compose version &> /dev/null; then
        log_warning "Docker Compose not available, some features may be limited"
    fi

    # Check if BuildKit is available
    if ! docker buildx version &> /dev/null; then
        log_warning "Docker BuildKit not available, using legacy builder"
    fi

    log_success "Prerequisites check completed"
}

# Environment validation
validate_environment() {
    log_info "Validating environment..."

    # Change to project root
    cd "$PROJECT_ROOT"

    # Check if Dockerfile exists
    if [[ ! -f "Dockerfile" ]]; then
        log_error "Dockerfile not found in project root"
        exit 1
    fi

    # Check if package.json exists
    if [[ ! -f "package.json" ]]; then
        log_error "package.json not found"
        exit 1
    fi

    # Set build arguments
    export BUILD_DATE=$(date -u +'%Y-%m-%dT%H:%M:%SZ')
    export VCS_REF=$(git rev-parse HEAD 2>/dev/null || echo 'unknown')
    export VERSION=$VERSION

    log_success "Environment validation completed"
}

# Security scanning
run_security_scan() {
    log_info "Running security scan on dependencies..."

    # Run npm audit
    log_info "Running npm audit..."
    if npm audit --audit-level=high; then
        log_success "No high-severity vulnerabilities found"
    else
        log_warning "Vulnerabilities found. Review the output above."
    fi

    # Run Python security check if requirements.txt exists
    if [[ -f "requirements.txt" ]]; then
        log_info "Running Python dependency security check..."
        if command -v safety &> /dev/null; then
            safety check || log_warning "Safety check found issues"
        else
            log_warning "Safety not installed, skipping Python security check"
        fi
    fi

    log_success "Security scanning completed"
}

# Build Docker image
build_image() {
    log_info "Building Docker image: ${IMAGE_NAME}:${VERSION}"

    # Build arguments
    BUILD_ARGS=(
        "--build-arg" "BUILD_DATE=${BUILD_DATE}"
        "--build-arg" "VCS_REF=${VCS_REF}"
        "--build-arg" "VERSION=${VERSION}"
    )

    # Use BuildKit if available
    if command -v docker buildx &> /dev/null; then
        log_info "Using Docker BuildKit for multi-platform build..."
        docker buildx build \
            --platform linux/amd64,linux/arm64 \
            --push \
            "${BUILD_ARGS[@]}" \
            --tag "${IMAGE_NAME}:${VERSION}" \
            --tag "${IMAGE_NAME}:latest" \
            .
    else
        log_info "Using legacy Docker build..."
        docker build \
            "${BUILD_ARGS[@]}" \
            --tag "${IMAGE_NAME}:${VERSION}" \
            --tag "${IMAGE_NAME}:latest" \
            .
    fi

    log_success "Docker image built successfully"
}

# Image verification
verify_image() {
    log_info "Verifying built image..."

    # Test image
    log_info "Running basic image test..."
    if docker run --rm "${IMAGE_NAME}:${VERSION}" npm --version; then
        log_success "Image verification passed"
    else
        log_error "Image verification failed"
        exit 1
    fi
}

# Clean up old images
cleanup_old_images() {
    log_info "Cleaning up old images..."

    # Remove old versions (keep last 5)
    OLD_IMAGES=$(docker images "${IMAGE_NAME}" --format "table {{.Repository}}:{{.Tag}}" | grep -v latest | tail -n +6 || true)

    if [[ -n "$OLD_IMAGES" ]]; then
        echo "$OLD_IMAGES" | xargs -r docker rmi || true
        log_success "Old images cleaned up"
    else
        log_info "No old images to clean up"
    fi
}

# Push to registry
push_to_registry() {
    if [[ "${PUSH_TO_REGISTRY:-true}" == "true" ]]; then
        log_info "Pushing image to registry..."

        # Check if we're logged in to the registry
        if ! docker info | grep -q "Username"; then
            log_warning "Not logged into Docker registry. Use 'docker login' to push images."
            return 0
        fi

        docker push "${IMAGE_NAME}:${VERSION}"
        docker push "${IMAGE_NAME}:latest"

        log_success "Images pushed to registry"
    else
        log_info "Skipping registry push (PUSH_TO_REGISTRY=false)"
    fi
}

# Generate build report
generate_build_report() {
    log_info "Generating build report..."

    REPORT_FILE="${PROJECT_ROOT}/build-report-${VERSION}.json"

    # Get image information
    IMAGE_INFO=$(docker inspect "${IMAGE_NAME}:${VERSION}" | jq '.[0]')

    # Create report
    cat > "$REPORT_FILE" << EOF
{
    "build_info": {
        "version": "${VERSION}",
        "build_date": "${BUILD_DATE}",
        "vcs_ref": "${VCS_REF}",
        "image_name": "${IMAGE_NAME}",
        "registry": "${REGISTRY}"
    },
    "image_details": ${IMAGE_INFO},
    "build_completed": "$(date -u +'%Y-%m-%dT%H:%M:%SZ')"
}
EOF

    log_success "Build report generated: ${REPORT_FILE}"
}

# Main execution
main() {
    log_info "Starting production Docker build..."
    log_info "Building image: ${IMAGE_NAME}:${VERSION}"

    check_prerequisites
    validate_environment
    run_security_scan
    build_image
    verify_image
    push_to_registry
    cleanup_old_images
    generate_build_report

    log_success "Production Docker build completed successfully!"
    log_info "Image: ${IMAGE_NAME}:${VERSION}"

    if [[ "${PUSH_TO_REGISTRY:-true}" == "true" ]]; then
        log_info "Available at: ${REGISTRY}/${IMAGE_NAME##*/}:${VERSION}"
    fi
}

# Show usage
usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -v, --version VERSION    Set image version (default: git tag or 'latest')"
    echo "  -r, --registry REGISTRY  Set Docker registry (default: ghcr.io)"
    echo "  --no-push               Skip pushing to registry"
    echo "  -h, --help              Show this help message"
    echo ""
    echo "Environment variables:"
    echo "  VERSION                 Image version"
    echo "  DOCKER_REGISTRY         Docker registry"
    echo "  PUSH_TO_REGISTRY        Push to registry (default: true)"
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -v|--version)
            VERSION="$2"
            shift 2
            ;;
        -r|--registry)
            DOCKER_REGISTRY="$2"
            shift 2
            ;;
        --no-push)
            PUSH_TO_REGISTRY=false
            shift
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