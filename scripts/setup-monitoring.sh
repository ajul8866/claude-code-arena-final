#!/bin/bash

# Monitoring setup script for Claude Arena
# This script configures and starts the monitoring stack

set -e

# Configuration
ENABLE_ALERTS="${ENABLE_ALERTS:-true}"
GRAFANA_ADMIN_PASSWORD="${GRAFANA_ADMIN_PASSWORD:-admin}"
PROMETHEUS_RETENTION="${PROMETHEUS_RETENTION:-30d}"
ENVIRONMENT="${ENVIRONMENT:-development}"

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
    echo "  --disable-alerts         Disable alerting configuration"
    echo "  --grafana-password PASS   Set Grafana admin password"
    echo "  --environment ENV         Environment (development, staging, production)"
    echo "  -h, --help               Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0"
    echo "  $0 --environment production --grafana-password secure123"
}

# Function to check prerequisites
check_prerequisites() {
    log "Checking prerequisites..."

    # Check if Docker is running
    if ! docker info > /dev/null 2>&1; then
        error "Docker is not running"
    fi

    # Check if docker-compose is available
    if ! docker-compose --version > /dev/null 2>&1; then
        error "docker-compose is not available"
    fi

    # Check if main services are running
    if ! docker ps --format 'table {{.Names}}' | grep -q "claude-arena-api"; then
        error "Main application services are not running. Please start them first."
    fi

    log "Prerequisites check completed"
}

# Function to create monitoring directories
create_monitoring_directories() {
    log "Creating monitoring directories..."

    local directories=(
        "monitoring"
        "monitoring/grafana/dashboards"
        "monitoring/grafana/provisioning"
        "monitoring/grafana/provisioning/datasources"
        "monitoring/grafana/provisioning/dashboards"
        "grafana/dashboards"
        "data/prometheus"
        "data/grafana"
        "data/alertmanager"
    )

    for dir in "${directories[@]}"; do
        mkdir -p "$dir"
        log "Created directory: $dir"
    done
}

# Function to create Prometheus configuration
create_prometheus_config() {
    log "Creating Prometheus configuration..."

    cat > monitoring/prometheus.yml << EOF
global:
  scrape_interval: 15s
  evaluation_interval: 15s
  external_labels:
    environment: '$ENVIRONMENT'

rule_files:
  - "alert_rules.yml"

alerting:
  alertmanagers:
    - static_configs:
        - targets:
          - alertmanager:9093

scrape_configs:
  - job_name: 'prometheus'
    static_configs:
      - targets: ['localhost:9090']

  - job_name: 'claude-arena-api'
    static_configs:
      - targets: ['api:8000']
    metrics_path: '/metrics'
    scrape_interval: 30s

  - job_name: 'claude-arena-app'
    static_configs:
      - targets: ['app:8000']
    metrics_path: '/metrics'
    scrape_interval: 30s

  - job_name: 'postgres-exporter'
    static_configs:
      - targets: ['postgres-exporter:9187']
    scrape_interval: 30s

  - job_name: 'redis-exporter'
    static_configs:
      - targets: ['redis-exporter:9121']
    scrape_interval: 30s

  - job_name: 'node-exporter'
    static_configs:
      - targets: ['node-exporter:9100']
    scrape_interval: 30s

  - job_name: 'cadvisor'
    static_configs:
      - targets: ['cadvisor:8080']
    scrape_interval: 30s
    metrics_path: '/metrics'
EOF

    log "Prometheus configuration created"
}

# Function to create alert rules
create_alert_rules() {
    if [ "$ENABLE_ALERTS" != "true" ]; then
        log "Alerting is disabled"
        return 0
    fi

    log "Creating alert rules..."

    cat > monitoring/alert_rules.yml << EOF
groups:
  - name: claude-arena.rules
    rules:
      # Service availability alerts
      - alert: ServiceDown
        expr: up == 0
        for: 1m
        labels:
          severity: critical
        annotations:
          summary: "Service {{ \$labels.job }} is down"
          description: "Service {{ \$labels.job }} on {{ \$labels.instance }} has been down for more than 1 minute."

      # Application-specific alerts
      - alert: HighErrorRate
        expr: rate(http_requests_total{status=~"5.."}[5m]) > 0.1
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "High error rate detected"
          description: "Error rate is {{ \$value }} errors per second on {{ \$labels.instance }}."

      # Database alerts
      - alert: PostgreSQLDown
        expr: up{job="postgres-exporter"} == 0
        for: 1m
        labels:
          severity: critical
        annotations:
          summary: "PostgreSQL is down"
          description: "PostgreSQL database has been down for more than 1 minute."

      # Redis alerts
      - alert: RedisDown
        expr: up{job="redis-exporter"} == 0
        for: 1m
        labels:
          severity: critical
        annotations:
          summary: "Redis is down"
          description: "Redis cache has been down for more than 1 minute."
EOF

    log "Alert rules created"
}

# Function to create AlertManager configuration
create_alertmanager_config() {
    if [ "$ENABLE_ALERTS" != "true" ]; then
        log "AlertManager configuration is disabled"
        return 0
    fi

    log "Creating AlertManager configuration..."

    cat > monitoring/alertmanager.yml << EOF
global:
  smtp_smarthost: 'localhost:587'
  smtp_from: 'alerts@claude-arena.local'

route:
  group_by: ['alertname']
  group_wait: 10s
  group_interval: 10s
  repeat_interval: 1h
  receiver: 'web.hook'

receivers:
  - name: 'web.hook'
    webhook_configs:
      - url: 'http://127.0.0.1:5001/'
EOF

    log "AlertManager configuration created"
}

# Function to create Grafana datasource configuration
create_grafana_datasources() {
    log "Creating Grafana datasource configuration..."

    cat > monitoring/grafana/provisioning/datasources/prometheus.yml << EOF
apiVersion: 1

datasources:
  - name: Prometheus
    type: prometheus
    access: proxy
    url: http://prometheus:9090
    isDefault: true
    editable: true
EOF

    log "Grafana datasource configuration created"
}

# Function to create Grafana dashboard configuration
create_grafana_dashboards() {
    log "Creating Grafana dashboard configuration..."

    cat > monitoring/grafana/provisioning/dashboards/dashboards.yml << EOF
apiVersion: 1

providers:
  - name: 'claude-arena-dashboards'
    orgId: 1
    folder: ''
    type: file
    disableDeletion: false
    updateIntervalSeconds: 10
    allowUiUpdates: true
    options:
      path: /etc/grafana/provisioning/dashboards
EOF

    # Create sample dashboard
    cat > monitoring/grafana/dashboards/overview.json << 'EOF'
{
  "dashboard": {
    "id": null,
    "title": "Claude Arena Overview",
    "tags": ["claude-arena"],
    "timezone": "browser",
    "panels": [
      {
        "id": 1,
        "title": "Service Status",
        "type": "stat",
        "targets": [
          {
            "expr": "up",
            "refId": "A"
          }
        ],
        "gridPos": {"h": 8, "w": 12, "x": 0, "y": 0}
      }
    ],
    "time": {
      "from": "now-1h",
      "to": "now"
    },
    "refresh": "30s"
  }
}
EOF

    log "Grafana dashboard configuration created"
}

# Function to create additional dashboard files
create_dashboard_files() {
    log "Creating dashboard files..."

    # Copy monitoring dashboard to grafana directory
    if [ -f "monitoring/grafana/dashboards/overview.json" ]; then
        cp monitoring/grafana/dashboards/overview.json grafana/dashboards/
    fi

    # Create main dashboard file
    cat > grafana/dashboards/claude-arena-dashboard.json << 'EOF'
{
  "dashboard": {
    "id": null,
    "title": "Claude Arena Dashboard",
    "tags": ["claude-arena"],
    "timezone": "browser",
    "panels": [
      {
        "id": 1,
        "title": "Service Status",
        "type": "stat",
        "targets": [
          {
            "expr": "up",
            "refId": "A",
            "legendFormat": "{{ job }}"
          }
        ],
        "gridPos": {"h": 8, "w": 12, "x": 0, "y": 0}
      }
    ],
    "time": {
      "from": "now-1h",
      "to": "now"
    },
    "refresh": "30s"
  }
}
EOF

    log "Dashboard files created"
}

# Function to start monitoring services
start_monitoring_services() {
    log "Starting monitoring services..."

    # Set environment variables
    export GF_SECURITY_ADMIN_PASSWORD="$GRAFANA_ADMIN_PASSWORD"
    export ENVIRONMENT="$ENVIRONMENT"

    # Start main monitoring stack
    docker-compose --profile monitoring up -d

    # Start monitoring exporters
    if [ -f "docker-compose.monitoring.yml" ]; then
        docker-compose -f docker-compose.monitoring.yml up -d
    fi

    log "Monitoring services started"
}

# Function to wait for services
wait_for_services() {
    log "Waiting for monitoring services to be ready..."

    local services=("prometheus:9090" "grafana:3000")
    local max_wait=60
    local wait_interval=5

    for service in "${services[@]}"; do
        local service_name=$(echo "$service" | cut -d: -f1)
        local port=$(echo "$service" | cut -d: -f2)
        local wait_time=0

        log "Waiting for $service_name..."

        while [ $wait_time -lt $max_wait ]; do
            if curl -f -s "http://localhost:$port" > /dev/null 2>&1; then
                log "$service_name is ready"
                break
            fi

            sleep $wait_interval
            wait_time=$((wait_time + wait_interval))
        done

        if [ $wait_time -ge $max_wait ]; then
            warn "$service_name not ready after ${max_wait}s"
        fi
    done
}

# Function to verify monitoring setup
verify_monitoring_setup() {
    log "Verifying monitoring setup..."

    # Check Prometheus targets
    local prometheus_targets=$(curl -s http://localhost:9090/api/v1/targets 2>/dev/null | jq -r '.data.activeTargets[] | select(.health=="up") | .labels.job' 2>/dev/null || echo "")

    if [ -n "$prometheus_targets" ]; then
        log "Prometheus targets are up:"
        echo "$prometheus_targets"
    else
        warn "Some Prometheus targets may be down"
    fi

    # Check Grafana datasource
    local grafana_health=$(curl -s http://admin:$GRAFANA_ADMIN_PASSWORD@localhost:3000/api/health 2>/dev/null | jq -r '.database' 2>/dev/null || echo "unknown")
    log "Grafana database status: $grafana_health"

    log "Monitoring setup verification completed"
}

# Function to display access information
display_access_info() {
    log "Monitoring services are now accessible at:"
    echo ""
    echo "Prometheus:     http://localhost:9090"
    echo "Grafana:        http://localhost:3001"
    echo "  Username:     admin"
    echo "  Password:     $GRAFANA_ADMIN_PASSWORD"
    echo "AlertManager:   http://localhost:9093"
    echo "Node Exporter:  http://localhost:9100/metrics"
    echo "cAdvisor:       http://localhost:8080"
    echo ""
    log "Dashboard URLs:"
    echo "- Claude Arena Overview: http://localhost:3001/d/claude-arena-overview"
    echo "- Custom dashboards: http://localhost:3001/dashboard/import"
    echo ""
    log "To stop monitoring services: docker-compose --profile monitoring down"
}

# Main setup function
main() {
    # Parse command line arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            --disable-alerts)
                ENABLE_ALERTS="false"
                shift
                ;;
            --grafana-password)
                GRAFANA_ADMIN_PASSWORD="$2"
                shift 2
                ;;
            --environment)
                ENVIRONMENT="$2"
                shift 2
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

    log "Setting up Claude Arena monitoring stack"
    info "Environment: $ENVIRONMENT"
    info "Alerts enabled: $ENABLE_ALERTS"

    # Setup workflow
    check_prerequisites
    create_monitoring_directories
    create_prometheus_config
    create_alert_rules
    create_alertmanager_config
    create_grafana_datasources
    create_grafana_dashboards
    create_dashboard_files
    start_monitoring_services
    wait_for_services
    verify_monitoring_setup
    display_access_info

    log "Monitoring setup completed successfully!"
}

# Handle script interruption
trap 'error "Monitoring setup interrupted"' INT TERM

# Run main function
main "$@"