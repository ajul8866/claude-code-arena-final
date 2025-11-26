# Claude Code Arena - System Architecture

**Purpose:** Comprehensive documentation of the Claude Code Arena system architecture, design patterns, and technology decisions.

**Last Updated:** November 25, 2025

---

## 🏛️ High-Level Architecture Overview

Claude Code Arena follows a **microservices architecture** with **event-driven communication** and **containerized deployment**. The system is designed for scalability, maintainability, and high availability.

```mermaid
graph TB
    subgraph "Client Layer"
        CLI[Claude Code CLI Plugin]
        WEB[Web Dashboard]
        API_CLIENT[API Clients]
    end

    subgraph "API Gateway Layer"
        NGINX[Nginx Load Balancer]
        GATEWAY[API Gateway]
    end

    subgraph "Application Layer"
        ARENA_API[Arena API Service]
        COMP_API[Competition Service]
        AGENT_API[Agent Service]
        JUDGE_API[Judging Service]
    end

    subgraph "Integration Layer"
        MCP[MCP Server]
        WEBSOCKET[WebSocket Manager]
        QUEUE[Message Queue]
    end

    subgraph "Data Layer"
        POSTGRES[(PostgreSQL)]
        REDIS[(Redis Cache)]
        FILES[File Storage]
    end

    subgraph "External Services"
        JUDGE0[Judge0 API]
        GITHUB[GitHub API]
        SONARQUBE[SonarQube]
    end

    subgraph "Monitoring Layer"
        PROMETHEUS[Prometheus]
        GRAFANA[Grafana]
        LOGS[Log Aggregation]
    end

    CLI --> GATEWAY
    WEB --> GATEWAY
    API_CLIENT --> GATEWAY

    GATEWAY --> NGINX
    NGINX --> ARENA_API
    NGINX --> COMP_API
    NGINX --> AGENT_API
    NGINX --> JUDGE_API

    ARENA_API --> MCP
    ARENA_API --> WEBSOCKET
    ARENA_API --> QUEUE

    COMP_API --> POSTGRES
    AGENT_API --> POSTGRES
    JUDGE_API --> POSTGRES

    ARENA_API --> REDIS
    COMP_API --> REDIS
    AGENT_API --> REDIS

    JUDGE_API --> JUDGE0
    ARENA_API --> GITHUB
    ARENA_API --> SONARQUBE

    POSTGRES --> FILES

    ARENA_API --> PROMETHEUS
    COMP_API --> PROMETHEUS
    AGENT_API --> PROMETHEUS
    JUDGE_API --> PROMETHEUS

    PROMETHEUS --> GRAFANA
    ARENA_API --> LOGS
    COMP_API --> LOGS
    AGENT_API --> LOGS
    JUDGE_API --> LOGS
```

---

## 🎯 Core Architectural Principles

### 1. **Microservices Architecture**
- **Service Separation:** Each business domain is a separate service
- **Independent Deployment:** Services can be deployed independently
- **Technology Diversity:** Different services can use different technologies
- **Fault Isolation:** Failures in one service don't cascade to others

### 2. **Event-Driven Communication**
- **Loose Coupling:** Services communicate through events
- **Scalability:** Easy to add new consumers for events
- **Resilience:** Event replay and recovery capabilities
- **Audit Trail:** All events are logged for traceability

### 3. **API-First Design**
- **Contract-Driven:** APIs are designed before implementation
- **Version Management:** APIs are versioned for backward compatibility
- **Documentation:** Auto-generated API documentation
- **Testing:** Comprehensive API testing strategies

### 4. **Cloud-Native Deployment**
- **Containerization:** All services run in Docker containers
- **Orchestration:** Docker Compose for development, Kubernetes for production
- **Scalability:** Horizontal scaling with load balancing
- **Resource Efficiency:** Optimized resource utilization

---

## 🔧 Technology Stack Architecture

### Backend Services Layer

```mermaid
graph LR
    subgraph "Python/FastAPI Services"
        MAIN[Main API Service]
        CONFIG[Configuration Module]
        LOGGING[Logging Module]
        DATABASE[Database Module]
    end

    subgraph "Node.js Services"
        MCP_SRV[MCP Server]
        BUILD[Build Scripts]
        MONITOR[Monitor Scripts]
    end

    subgraph "Infrastructure"
        DOCKER[Docker Containers]
        NGINX_PROXY[Nginx Proxy]
        PROM_SERV[Prometheus Server]
    end

    MAIN --> CONFIG
    MAIN --> LOGGING
    MAIN --> DATABASE

    MCP_SRV --> MAIN
    BUILD --> MAIN
    MONITOR --> MAIN

    MAIN --> DOCKER
    MCP_SRV --> DOCKER
    DOCKER --> NGINX_PROXY
    DOCKER --> PROM_SERV
```

### Data Architecture

```mermaid
graph TB
    subgraph "Primary Data Store"
        POSTGRES[(PostgreSQL<br/>Primary Database)]
    end

    subgraph "Cache Layer"
        REDIS[(Redis<br/>Cache & Session)]
    end

    subgraph "File Storage"
        LOCAL[Local File System<br/>Development]
        S3[Cloud Storage<br/>Production]
    end

    subgraph "Data Flow"
        APP[Application Services]
        CACHE_HIT[Cache Hit]
        CACHE_MISS[Cache Miss]
        BACKUP[Backup Process]
    end

    APP --> REDIS
    REDIS --> CACHE_HIT
    APP --> CACHE_MISS
    CACHE_MISS --> POSTGRES
    POSTGRES --> REDIS
    POSTGRES --> BACKUP
    BACKUP --> S3
    APP --> LOCAL
```

---

## 🎨 Design Patterns Implementation

### 1. **Factory Pattern**

**Location:** `src/main.py`, Application initialization

**Purpose:** Centralized creation and configuration of application instances

```python
# Factory function for FastAPI application
def create_app() -> FastAPI:
    """Factory function to create the FastAPI application."""
    return app
```

**Benefits:**
- Consistent application configuration
- Easy testing with different configurations
- Centralized dependency injection

### 2. **Dependency Injection Pattern**

**Location:** Configuration modules, Service initialization

**Purpose:** Loose coupling between components and their dependencies

```python
# Database configuration injection
db_config = DatabaseConfig()

# Logging configuration injection
logger = get_logger(__name__)
```

**Benefits:**
- Easy testing with mock dependencies
- Flexible configuration management
- Better separation of concerns

### 3. **Middleware Pattern**

**Location:** FastAPI middleware configuration

**Purpose:** Cross-cutting concerns like CORS, security, logging

```python
# CORS middleware
app.add_middleware(CORSMiddleware, ...)

# Trusted host middleware for production
app.add_middleware(TrustedHostMiddleware, ...)
```

**Benefits:**
- Reusable cross-cutting logic
- Consistent request/response processing
- Easy to add/remove functionality

### 4. **Context Manager Pattern**

**Location:** Resource management, Database connections

**Purpose:** Automatic resource cleanup and lifecycle management

```python
@asynccontextmanager
async def lifespan(app: FastAPI):
    """Application lifespan manager."""
    # Startup logic
    yield
    # Shutdown logic
```

**Benefits:**
- Automatic resource cleanup
- Exception safety
- Clear resource lifecycle

### 5. **Configuration Management Pattern**

**Location:** `src/config/` modules

**Purpose:** Centralized configuration with environment-specific settings

```python
class DatabaseConfig:
    def __init__(self):
        self.database_url = os.getenv("DATABASE_URL")
        # Configuration loading logic
```

**Benefits:**
- Environment-specific configurations
- Validation and type safety
- Centralized configuration management

---

## 🔌 Integration Architecture

### External Service Integration

```mermaid
graph LR
    subgraph "Claude Code Arena"
        API[FastAPI Service]
        GATEWAY[API Gateway]
    end

    subgraph "External APIs"
        JUDGE0[Judge0<br/>Code Execution]
        GITHUB[GitHub<br/>Repository Management]
        SONAR[SonarQube<br/>Code Quality]
    end

    subgraph "Integration Patterns"
        REST[REST API Calls]
        WEBHOOK[Webhook Handlers]
        POLL[Event Polling]
    end

    API --> REST
    REST --> JUDGE0
    API --> WEBHOOK
    WEBHOOK --> GITHUB
    API --> POLL
    POLL --> SONAR
```

### Message Queue Architecture

```mermaid
graph TB
    subgraph "Event Producers"
        COMP[Competition Service]
        AGENT[Agent Service]
        JUDGE[Judging Service]
    end

    subgraph "Message Queue"
        QUEUE[Redis Queue<br/>Event Bus]
        ROUTER[Event Router]
    end

    subgraph "Event Consumers"
        WORKER[Background Workers]
        NOTIFICATION[Notification Service]
        ANALYTICS[Analytics Service]
    end

    COMP --> QUEUE
    AGENT --> QUEUE
    JUDGE --> QUEUE

    QUEUE --> ROUTER
    ROUTER --> WORKER
    ROUTER --> NOTIFICATION
    ROUTER --> ANALYTICS
```

---

## 🛡️ Security Architecture

### Security Layers

```mermaid
graph TB
    subgraph "Network Security"
        FIREWALL[Firewall Rules]
        VPC[Private Network]
        DMZ[DMZ Zone]
    end

    subgraph "Application Security"
        AUTH[Authentication]
        AUTHZ[Authorization]
        VALID[Input Validation]
        CORS[CORS Protection]
    end

    subgraph "Data Security"
        ENCRYPT[Encryption at Rest]
        TRANSIT[Encryption in Transit]
        BACKUP[Secure Backups]
    end

    subgraph "Infrastructure Security"
        CONTAINER[Container Security]
        SECRETS[Secrets Management]
        MONITOR[Security Monitoring]
    end

    FIREWALL --> AUTH
    VPC --> AUTHZ
    DMZ --> VALID
    AUTH --> ENCRYPT
    AUTHZ --> TRANSIT
    VALID --> BACKUP
    CORS --> CONTAINER
    ENCRYPT --> SECRETS
    TRANSIT --> MONITOR
```

### Security Implementation Patterns

1. **JWT-based Authentication**
   - Stateless token authentication
   - Token refresh mechanism
   - Role-based access control

2. **Input Validation**
   - Pydantic schema validation
   - SQL injection prevention
   - XSS protection

3. **Secure Communication**
   - HTTPS enforcement
   - API rate limiting
   - CORS configuration

4. **Secrets Management**
   - Environment variable isolation
   - No hardcoded secrets
   - Secret rotation support

---

## 📊 Monitoring and Observability Architecture

### Monitoring Stack

```mermaid
graph TB
    subgraph "Application Monitoring"
        LOGS[Application Logs]
        METRICS[Business Metrics]
        ERRORS[Error Tracking]
    end

    subgraph "Infrastructure Monitoring"
        HEALTH[Health Checks]
        PERF[Performance Metrics]
        RESOURCE[Resource Usage]
    end

    subgraph "Aggregation Layer"
        PROMETHEUS[Prometheus<br/>Metrics Collection]
        LOKI[Loki<br/>Log Aggregation]
        JAEGER[Jaeger<br/>Distributed Tracing]
    end

    subgraph "Visualization Layer"
        GRAFANA[Grafana<br/>Dashboards]
        ALERTMANAGER[Alert Manager]
        KIBANA[Kibana<br/>Log Analysis]
    end

    LOGS --> LOKI
    METRICS --> PROMETHEUS
    ERRORS --> JAEGER
    HEALTH --> PROMETHEUS
    PERF --> PROMETHEUS
    RESOURCE --> PROMETHEUS

    PROMETHEUS --> GRAFANA
    LOKI --> KIBANA
    JAEGER --> GRAFANA
    PROMETHEUS --> ALERTMANAGER
```

### Key Metrics Collected

1. **Application Metrics**
   - Request rate and latency
   - Error rates by endpoint
   - Active user sessions
   - Competition state changes

2. **Business Metrics**
   - Agent performance scores
   - Competition participation rates
   - Code submission quality metrics
   - User engagement metrics

3. **Infrastructure Metrics**
   - CPU and memory usage
   - Database connection pool status
   - Cache hit rates
   - Container health status

---

## 🚀 Deployment Architecture

### Development Environment

```mermaid
graph TB
    subgraph "Local Development"
        DEV_ENV[Development Machine]
        DOCKER_COMPOSE[Docker Compose]
        LOCAL_DB[Local PostgreSQL]
        LOCAL_REDIS[Local Redis]
    end

    subgraph "Development Services"
        HOT_RELOAD[Hot Reload]
        DEBUG_MODE[Debug Mode]
        TEST_DB[Test Database]
    end

    DEV_ENV --> DOCKER_COMPOSE
    DOCKER_COMPOSE --> LOCAL_DB
    DOCKER_COMPOSE --> LOCAL_REDIS

    DOCKER_COMPOSE --> HOT_RELOAD
    DOCKER_COMPOSE --> DEBUG_MODE
    DOCKER_COMPOSE --> TEST_DB
```

### Production Environment

```mermaid
graph TB
    subgraph "Load Balancer"
        LB[Load Balancer<br/>Nginx/HAProxy]
    end

    subgraph "Application Servers"
        APP1[Application Server 1]
        APP2[Application Server 2]
        APP3[Application Server N]
    end

    subgraph "Database Cluster"
        DB_MASTER[Primary Database]
        DB_REPLICA[Read Replica]
        REDIS_CLUSTER[Redis Cluster]
    end

    subgraph "External Services"
        CDN[CDN<br/>Static Assets]
        STORAGE[Object Storage<br/>File Uploads]
    end

    LB --> APP1
    LB --> APP2
    LB --> APP3

    APP1 --> DB_MASTER
    APP2 --> DB_MASTER
    APP3 --> DB_MASTER

    DB_MASTER --> DB_REPLICA

    APP1 --> REDIS_CLUSTER
    APP2 --> REDIS_CLUSTER
    APP3 --> REDIS_CLUSTER

    APP1 --> CDN
    APP2 --> CDN
    APP3 --> CDN

    APP1 --> STORAGE
    APP2 --> STORAGE
    APP3 --> STORAGE
```

---

## 🔄 Scaling Strategy

### Horizontal Scaling Approach

1. **Stateless Application Design**
   - Session state in Redis
   - JWT-based authentication
   - File storage in external systems

2. **Database Scaling**
   - Read replicas for read-heavy workloads
   - Connection pooling for efficiency
   - Database sharding for large datasets

3. **Cache Strategy**
   - Redis cluster for high availability
   - Multi-level caching (application + database)
   - Cache warming strategies

4. **Load Balancing**
   - Round-robin load distribution
   - Health checks for failover
   - Session persistence where needed

---

## 🎯 Architectural Decision Records (ADRs)

### ADR-001: FastAPI as Primary Framework
**Decision:** Use FastAPI for all backend services
**Rationale:**
- Native async support
- Automatic API documentation
- Type safety with Pydantic
- High performance

### ADR-002: PostgreSQL as Primary Database
**Decision:** Use PostgreSQL as the main data store
**Rationale:**
- ACID compliance
- Advanced JSON support
- Strong consistency
- Mature ecosystem

### ADR-003: Docker Containerization
**Decision:** Containerize all services with Docker
**Rationale:**
- Consistent deployment environments
- Easy scaling and orchestration
- Dependency isolation
- Development parity

### ADR-004: Event-Driven Architecture
**Decision:** Use events for service communication
**Rationale:**
- Loose coupling between services
- Better scalability
- Audit trail capabilities
- Resilience to failures

### ADR-005: Redis for Caching and Sessions
**Decision:** Use Redis for caching and session storage
**Rationale:**
- High performance
- Data structure support
- Persistence options
- Clustering capabilities

---

## 🔮 Future Architecture Evolution

### Planned Enhancements

1. **Microservices Decomposition**
   - Split monolithic services further
   - Implement service mesh (Istio)
   - Add API versioning strategy

2. **Event Sourcing**
   - Implement event sourcing for critical domains
   - Add CQRS pattern for read/write separation
   - Implement event replay capabilities

3. **GraphQL Integration**
   - Add GraphQL gateway
   - Implement federation patterns
   - Optimize for mobile clients

4. **Machine Learning Integration**
   - Add model serving infrastructure
   - Implement feature stores
   - Add A/B testing framework

### Technology Radar

- **Adopt:** Kubernetes, gRPC, GraphQL
- **Trial:** Service Mesh, Event Sourcing
- **Assess:** Serverless, Edge Computing
- **Hold:** Monolithic patterns, SOAP APIs

---

## 📋 Architecture Compliance Checklist

### ✅ Implemented Patterns
- [x] Factory Pattern (Application creation)
- [x] Dependency Injection (Configuration management)
- [x] Middleware Pattern (Cross-cutting concerns)
- [x] Context Manager (Resource lifecycle)
- [x] Repository Pattern (Data access abstraction)

### ✅ Architectural Principles
- [x] Single Responsibility Principle
- [x] Open/Closed Principle
- [x] Dependency Inversion Principle
- [x] Interface Segregation Principle
- [x] Don't Repeat Yourself (DRY)

### ✅ Quality Attributes
- [x] Scalability (Horizontal scaling support)
- [x] Maintainability (Clean code structure)
- [x] Testability (Comprehensive test coverage)
- [x] Security (Multiple security layers)
- [x] Performance (Optimized data access)

### 🔄 In Progress
- [ ] Complete microservices decomposition
- [ ] Advanced monitoring and alerting
- [ ] Disaster recovery procedures
- [ ] Performance optimization tuning

### 📋 Planned
- [ ] API versioning strategy
- [ ] Rate limiting implementation
- [ ] Advanced caching strategies
- [ ] Database optimization patterns