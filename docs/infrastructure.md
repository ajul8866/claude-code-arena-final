# Claude Arena Infrastructure Documentation

## Overview

This document describes the infrastructure components, deployment procedures, and operational guidelines for the Claude Arena application.

## Architecture Components

### Core Services

1. **Application Services**
   - **API Service** (`claude-arena-api`): Main FastAPI application
   - **App Service** (`claude-arena-app`): Additional application instance for scaling

2. **Data Layer**
   - **PostgreSQL** (`claude-arena-postgres`): Primary database
   - **Redis** (`claude-arena-redis`): Caching and session storage

3. **Monitoring Stack**
   - **Prometheus** (`claude-arena-prometheus`): Metrics collection
   - **Grafana** (`claude-arena-grafana`): Visualization and alerting

### Docker Infrastructure

#### Network Configuration
- **Network**: `arena-network` (bridge network, subnet: 172.20.0.0/16)
- **Service Discovery**: Containers communicate using Docker DNS
- **Port Mapping**: Development only, production uses internal networking

#### Volume Management
- **Database Data**: `postgres_data` (PostgreSQL data persistence)
- **Redis Data**: `redis_data` (Redis persistence)
- **Grafana Data**: `grafana_data` (Dashboard and configuration storage)
- **Application Data**: `uploads` (User uploads), `logs` (Application logs)

#### Security Configuration
- **Non-root Users**: All containers run as non-root users where possible
- **Resource Limits**: CPU and memory limits configured for production
- **Health Checks**: All services have comprehensive health checks
- **Network Isolation**: Services communicate within isolated network

## Deployment Environments

### Development Environment
- **Purpose**: Local development and testing
- **Configuration**: `docker-compose.yml`
- **Features**: Hot reloading, debug mode, volume mounts
- **Monitoring**: Optional monitoring stack

### Staging Environment
- **Purpose**: Pre-production testing
- **Configuration**: `docker-compose.yml` + `docker-compose.staging.yml`
- **Features**: Production-like configuration, staging data
- **Monitoring**: Full monitoring stack enabled

### Production Environment
- **Purpose**: Production deployment
- **Configuration**: `docker-compose.yml` + `docker-compose.production.yml`
- **Features**: High availability, security hardening, performance optimization
- **Monitoring**: Full monitoring with alerting

## Deployment Procedures

### Prerequisites
1. **Docker Engine** 20.10+
2. **Docker Compose** 2.0+
3. **System Requirements**: Minimum 4GB RAM, 20GB storage
4. **Environment Variables**: Proper configuration for target environment

### Deployment Steps

#### 1. Environment Setup
```bash
# Set environment
export ENVIRONMENT=production

# Configure environment variables
cp .env.example .env.production
# Edit .env.production with production values
```

#### 2. Infrastructure Deployment
```bash
# Deploy using script
./scripts/deploy.sh production

# Or manually
docker-compose -f docker-compose.yml -f docker-compose.production.yml up -d
```

#### 3. Health Verification
```bash
# Run infrastructure tests
./scripts/test-infrastructure.sh --environment production

# Check service status
docker-compose ps
```

#### 4. Monitoring Setup
```bash
# Enable monitoring profile
docker-compose --profile monitoring up -d

# Access dashboards
# Grafana: http://localhost:3001
# Prometheus: http://localhost:9090
```

### Deployment Scripts

#### Automated Deployment
- **Script**: `scripts/deploy.sh`
- **Features**: Pre-deployment checks, backup, rollback, health verification
- **Usage**: `./scripts/deploy.sh <environment> [version]`

#### Infrastructure Testing
- **Script**: `scripts/test-infrastructure.sh`
- **Features**: Comprehensive infrastructure validation
- **Usage**: `./scripts/test-infrastructure.sh --environment <env>`

## Data Management

### Backup Procedures

#### Automated Backups
- **Script**: `scripts/backup.sh`
- **Schedule**: Daily via cron
- **Retention**: 7 days (configurable)
- **Components**: Database, Redis, application data, volumes

#### Manual Backup
```bash
# Create full backup
./scripts/backup.sh

# Custom backup location
BACKUP_DIR=/custom/path ./scripts/backup.sh
```

### Restore Procedures

#### Automated Restore
- **Script**: `scripts/restore.sh`
- **Features**: Integrity verification, service orchestration
- **Usage**: `./scripts/restore.sh <backup_file>`

#### Manual Restore Steps
1. Stop services: `docker-compose down`
2. Restore database: `gunzip < backup.sql.gz | docker exec -i postgres psql`
3. Restore Redis: `docker cp backup.rdb redis:/data/dump.rdb`
4. Start services: `docker-compose up -d`

## Monitoring and Observability

### Metrics Collection

#### Application Metrics
- **HTTP Requests**: Rate, latency, status codes
- **Database Operations**: Query performance, connection pool
- **Cache Performance**: Hit rate, memory usage
- **System Resources**: CPU, memory, disk, network

#### Infrastructure Metrics
- **Container Health**: Status, restarts, resource usage
- **Database Health**: Connections, query performance, replication lag
- **Cache Health**: Memory usage, eviction rate, connectivity

### Alerting Rules

#### Critical Alerts
- Service down (any core service)
- High error rate (>5% of requests)
- Database connection failures
- Disk space >90%

#### Warning Alerts
- High response time (>1s 95th percentile)
- Elevated error rate (>1% of requests)
- High memory usage (>85%)
- Frequent container restarts

### Dashboard Access

#### Grafana Dashboards
- **URL**: http://localhost:3001
- **Authentication**: Admin user (configure password)
- **Dashboards**: System overview, application metrics, database performance

#### Prometheus Metrics
- **URL**: http://localhost:9090
- **Query Interface**: Advanced metric queries
- **Alert Manager**: Alert rule management

## Security Considerations

### Container Security
- **Base Images**: Use minimal, trusted base images
- **Image Scanning**: Regular vulnerability scanning with Trivy
- **User Permissions**: Non-root container users
- **Resource Limits**: Prevent resource exhaustion attacks

### Network Security
- **Internal Networks**: Service-to-service communication isolation
- **Port Exposure**: Minimal port exposure to external world
- **TLS/SSL**: Encrypted communication in production
- **Firewall Rules**: Restrict access to management interfaces

### Data Security
- **Encryption**: Data at rest and in transit
- **Access Control**: Database user permissions
- **Secrets Management**: Environment variable protection
- **Audit Logging**: Access and modification logging

## Performance Optimization

### Database Optimization
- **Connection Pooling**: Efficient database connection management
- **Indexing Strategy**: Optimize query performance
- **Query Optimization**: Regular query performance analysis
- **Resource Allocation**: Appropriate memory and CPU allocation

### Application Optimization
- **Caching Strategy**: Redis caching for frequently accessed data
- **Load Balancing**: Multiple application instances
- **Resource Limits**: Optimal container resource allocation
- **Health Checks**: Fast and reliable health checks

### Infrastructure Optimization
- **Volume Performance**: Use appropriate volume drivers
- **Network Configuration**: Optimize Docker networking
- **Monitoring Overhead**: Minimal monitoring impact
- **Backup Performance**: Efficient backup strategies

## Troubleshooting

### Common Issues

#### Service Startup Failures
```bash
# Check container logs
docker-compose logs <service_name>

# Check service status
docker-compose ps

# Inspect configuration
docker-compose config
```

#### Database Connectivity Issues
```bash
# Test database connection
docker exec postgres pg_isready -U postgres

# Check database logs
docker-compose logs postgres

# Verify network connectivity
docker exec api ping postgres
```

#### Performance Issues
```bash
# Check resource usage
docker stats

# Analyze slow queries
docker exec postgres psql -U postgres -d claude_code_arena -c "SELECT query, mean_time FROM pg_stat_statements ORDER BY mean_time DESC LIMIT 10;"

# Check system resources
df -h
free -h
```

### Emergency Procedures

#### Service Recovery
```bash
# Restart all services
docker-compose restart

# Restart specific service
docker-compose restart <service_name>

# Force recreation
docker-compose up -d --force-recreate <service_name>
```

#### Data Recovery
```bash
# Restore from latest backup
./scripts/restore.sh /backups/latest_backup.tar.gz

# Emergency database recovery
docker-compose down postgres
docker volume rm postgres_data
docker volume create postgres_data
# Then restore from backup
```

## Maintenance Procedures

### Regular Maintenance

#### Daily Tasks
- Monitor system health and performance
- Check backup completion and integrity
- Review alert notifications
- Verify security scan results

#### Weekly Tasks
- Update container images
- Review and rotate logs
- Performance analysis and optimization
- Security patch assessment

#### Monthly Tasks
- Backup testing and validation
- Capacity planning review
- Security audit
- Documentation updates

### Update Procedures

#### Application Updates
```bash
# Pull latest code
git pull origin main

# Build new images
docker-compose build

# Deploy with zero downtime
./scripts/deploy.sh production
```

#### Infrastructure Updates
```bash
# Update Docker images
docker-compose pull

# Recreate services with new images
docker-compose up -d

# Verify functionality
./scripts/test-infrastructure.sh
```

## Capacity Planning

### Resource Requirements

#### Minimum Requirements
- **CPU**: 2 cores
- **Memory**: 4GB RAM
- **Storage**: 20GB SSD
- **Network**: 100Mbps

#### Recommended Requirements
- **CPU**: 4 cores
- **Memory**: 8GB RAM
- **Storage**: 100GB SSD
- **Network**: 1Gbps

### Scaling Considerations

#### Horizontal Scaling
- **Application Instances**: Multiple API containers behind load balancer
- **Database**: Read replicas for read-heavy workloads
- **Caching**: Redis cluster for high availability

#### Vertical Scaling
- **CPU**: Increase cores for CPU-intensive operations
- **Memory**: Increase RAM for larger datasets
- **Storage**: Use high-performance SSDs for I/O intensive operations

## Compliance and Auditing

### Logging Requirements
- **Application Logs**: All API requests and responses
- **Access Logs**: User authentication and authorization
- **System Logs**: Container and system events
- **Audit Logs**: Configuration changes and administrative actions

### Data Retention
- **Application Logs**: 30 days
- **Access Logs**: 90 days
- **Audit Logs**: 1 year
- **Backups**: 7 days (configurable)

### Security Standards
- **OWASP Top 10**: Protection against common web vulnerabilities
- **SOC 2**: Security and availability controls
- **GDPR**: Data protection and privacy compliance
- **ISO 27001**: Information security management

## Contact and Support

### Documentation Updates
- **Repository**: https://github.com/your-org/claude-arena
- **Documentation**: /docs directory
- **Issues**: GitHub Issues for bug reports and feature requests

### Emergency Contacts
- **Infrastructure Team**: infrastructure@yourcompany.com
- **Application Team**: application@yourcompany.com
- **Security Team**: security@yourcompany.com

### Monitoring Alerts
- **Critical**: Page immediately
- **Warning**: Email within 15 minutes
- **Info**: Daily digest

---

**Last Updated**: $(date)
**Version**: 1.0
**Maintainer**: Infrastructure Team