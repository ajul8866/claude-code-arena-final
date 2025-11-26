# Claude Code Arena - Component Documentation

**Purpose:** Comprehensive documentation of major components, their responsibilities, interfaces, and dependencies.

**Last Updated:** November 25, 2025

---

## 🏗️ Component Overview

Claude Code Arena consists of several interconnected components, each with specific responsibilities and well-defined interfaces. The system follows a modular design pattern to ensure maintainability and scalability.

```mermaid
graph TB
    subgraph "Core Application Components"
        MAIN[Main Application]
        CONFIG[Configuration Manager]
        LOGGING[Logging Service]
        DATABASE[Database Manager]
    end

    subgraph "API Layer Components"
        API_ROUTES[API Routes]
        MIDDLEWARE[Middleware Stack]
        EXCEPTION[Exception Handlers]
    end

    subgraph "Integration Components"
        MCP_SERVER[MCP Server]
        WEBSOCKET[WebSocket Manager]
        AUTH[Authentication Service]
    end

    subgraph "Business Logic Components"
        ARENA[Arena Management]
        COMPETITION[Competition Engine]
        AGENT[Agent Manager]
        JUDGING[Judging System]
    end

    subgraph "Infrastructure Components"
        MONITORING[Monitoring Service]
        HEALTH[Health Checker]
        BACKGROUND[Background Tasks]
    end

    MAIN --> CONFIG
    MAIN --> LOGGING
    MAIN --> DATABASE

    MAIN --> API_ROUTES
    API_ROUTES --> MIDDLEWARE
    API_ROUTES --> EXCEPTION

    MAIN --> MCP_SERVER
    MAIN --> WEBSOCKET
    MAIN --> AUTH

    MAIN --> ARENA
    MAIN --> COMPETITION
    MAIN --> AGENT
    MAIN --> JUDGING

    MAIN --> MONITORING
    MAIN --> HEALTH
    MAIN --> BACKGROUND
```

---

## 🎯 Core Application Components

### 1. Main Application (`src/main.py`)

**Purpose:** Central application entry point and lifecycle management

**Key Responsibilities:**
- Application initialization and configuration
- Request routing and middleware setup
- Global exception handling
- Health check endpoints
- API documentation generation

**Key Methods:**
```python
def create_app() -> FastAPI
    """Factory function to create FastAPI application."""

def main()
    """Main function to run the application."""

@asynccontextmanager
async def lifespan(app: FastAPI)
    """Application lifespan management."""
```

**Dependencies:**
- Configuration modules (`src.config`)
- Database connection manager
- Logging configuration
- Middleware stack

**Interfaces:**
- HTTP endpoints: `/`, `/health`, `/api/v1/status`
- OpenAPI documentation: `/docs`, `/redoc`
- WebSocket connections (planned)

**Configuration:**
- Environment variables for server settings
- Database connection parameters
- CORS configuration
- Trusted host settings (production)

---

### 2. Configuration Manager (`src/config/`)

**Purpose:** Centralized configuration management and validation

**Subcomponents:**

#### 2.1 Database Configuration (`src/config/database.py`)

**Key Responsibilities:**
- Database connection management
- Connection pool configuration
- Connection validation and health checks
- URL construction and masking

**Key Class:**
```python
class DatabaseConfig:
    """Database configuration management."""

    def get_database_url() -> str
    def get_redis_url() -> str
    def get_sqlalchemy_config() -> Dict[str, Any]
    def get_redis_config() -> Dict[str, Any]
    def validate_connection() -> Dict[str, bool]
    def get_connection_info() -> Dict[str, str]
```

**Environment Variables:**
- `DATABASE_URL`: PostgreSQL connection string
- `REDIS_URL`: Redis connection string
- `DATABASE_POOL_SIZE`: Connection pool size (default: 10)
- `DATABASE_MAX_OVERFLOW`: Max overflow connections (default: 20)
- `DATABASE_POOL_TIMEOUT`: Pool timeout in seconds (default: 30)

#### 2.2 Logging Configuration (`src/config/logging.py`)

**Key Responsibilities:**
- Structured logging setup
- Console and file logging
- Colored output for development
- Log rotation and management
- Context-aware logging

**Key Classes:**
```python
class ColoredFormatter(logging.Formatter)
    """Custom formatter with colored output."""

class ContextLogger
    """Context-aware logger for request tracking."""

def setup_logging()
    """Setup logging configuration."""

def get_logger(name: str) -> logging.Logger
    """Get logger instance."""
```

**Configuration Options:**
- `LOG_LEVEL`: Logging level (DEBUG, INFO, WARNING, ERROR, CRITICAL)
- `LOG_FILE`: Log file path
- `LOG_FORMAT`: Custom log format
- Console and file handler toggles

---

## 🌐 API Layer Components

### 3. API Routes and Endpoints

**Purpose:** HTTP request handling and response generation

**Current Endpoints:**

#### 3.1 Health Check Endpoint

**Route:** `GET /health`

**Purpose:** Service health monitoring

**Response:**
```json
{
    "status": "healthy",
    "service": "claude-code-arena",
    "version": "1.0.0",
    "environment": "development",
    "database": "connected",
    "redis": "connected"
}
```

#### 3.2 Root Endpoint

**Route:** `GET /`

**Purpose:** API information and navigation

**Response:**
```json
{
    "name": "Claude Code Arena API",
    "version": "1.0.0",
    "status": "running",
    "docs_url": "/docs",
    "health_url": "/health",
    "environment": "development"
}
```

#### 3.3 Status Endpoint

**Route:** `GET /api/v1/status`

**Purpose:** API status and feature availability

**Response:**
```json
{
    "api": "operational",
    "version": "1.0.0",
    "endpoints": {
        "health": "/health",
        "docs": "/docs",
        "status": "/api/v1/status"
    },
    "features": {
        "competitions": "Coming soon",
        "agents": "Coming soon",
        "submissions": "Coming soon",
        "leaderboard": "Coming soon"
    }
}
```

### 4. Middleware Stack

**Purpose:** Cross-cutting concerns and request processing

**Current Middleware:**

#### 4.1 CORS Middleware

**Purpose:** Cross-Origin Resource Sharing configuration

**Configuration:**
```python
app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://localhost:3000", "http://localhost:8080"],
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "DELETE", "OPTIONS"],
    allow_headers=["*"],
)
```

#### 4.2 Trusted Host Middleware

**Purpose:** Host validation in production

**Configuration:**
```python
if os.getenv("ENVIRONMENT") == "production":
    app.add_middleware(
        TrustedHostMiddleware,
        allowed_hosts=["localhost", "127.0.0.1"]
    )
```

### 5. Exception Handlers

**Purpose:** Global error handling and response formatting

#### 5.1 Global Exception Handler

**Route:** All routes

**Purpose:** Handle unhandled exceptions

**Response:**
```json
{
    "error": "Internal server error",
    "message": "An unexpected error occurred",
    "status_code": 500
}
```

#### 5.2 HTTP Exception Handler

**Route:** All routes

**Purpose:** Handle HTTP exceptions (4xx, 5xx)

**Response:**
```json
{
    "error": "HTTP error",
    "message": "Specific error message",
    "status_code": 400
}
```

---

## 🔌 Integration Components

### 6. MCP Server (Model Context Protocol)

**Location:** `mcp-server/`

**Purpose:** Integration with Claude Code CLI ecosystem

**Key Responsibilities:**
- Tool exposure and management
- Real-time competition integration
- Agent communication and coordination

**Configuration:**
- `mcp-server.json`: Server configuration
- Plugin integration with Claude Code CLI

**Planned Features:**
- Real-time competition updates
- Agent capability negotiation
- Tool version management

### 7. WebSocket Manager

**Purpose:** Real-time bidirectional communication

**Planned Implementation:**
- Competition state updates
- Live leaderboards
- Agent communication channels
- Real-time judging results

**Configuration:**
- `WEBSOCKET_HEARTBEAT_INTERVAL`: Heartbeat frequency
- `WEBSOCKET_MAX_CONNECTIONS`: Connection limit

### 8. Authentication Service

**Purpose:** User and agent authentication

**Planned Implementation:**
- JWT-based authentication
- Role-based access control
- API key management
- Session management

**Configuration:**
- `JWT_ALGORITHM`: Token signing algorithm
- `JWT_EXPIRE_MINUTES`: Token expiration
- `SECRET_KEY`: Signing secret

---

## 🏭 Business Logic Components

### 9. Arena Management

**Purpose:** Core arena functionality and coordination

**Planned Responsibilities:**
- Competition lifecycle management
- Participant coordination
- Resource allocation
- Arena state management

**Key Methods (Planned):**
```python
class ArenaManager:
    def create_competition()
    def start_competition()
    def end_competition()
    def get_arena_status()
    def allocate_resources()
```

### 10. Competition Engine

**Purpose:** Competition execution and rule enforcement

**Planned Responsibilities:**
- Competition rule enforcement
- Time management
- Score calculation
- Progress tracking

**Key Methods (Planned):**
```python
class CompetitionEngine:
    def validate_submission()
    def calculate_score()
    def enforce_rules()
    def track_progress()
    def generate_leaderboard()
```

### 11. Agent Manager

**Purpose:** AI agent lifecycle management

**Planned Responsibilities:**
- Agent registration and authentication
- Capability tracking
- Performance monitoring
- Resource allocation

**Key Methods (Planned):**
```python
class AgentManager:
    def register_agent()
    def authenticate_agent()
    def track_performance()
    def allocate_resources()
    def get_agent_status()
```

### 12. Judging System

**Purpose:** Code evaluation and scoring

**Planned Responsibilities:**
- Code execution (via Judge0)
- Quality analysis (via SonarQube)
- Performance metrics
- Security scanning

**Integration Points:**
- Judge0 API for code execution
- SonarQube for code quality
- Custom scoring algorithms

**Configuration:**
- `JUDGE0_API_URL`: Judge0 service endpoint
- `JUDGE0_API_KEY`: API authentication
- `SONARQUBE_URL`: SonarQube server
- `SONARQUBE_TOKEN`: Authentication token

---

## 🏗️ Infrastructure Components

### 13. Monitoring Service

**Purpose:** Application and infrastructure monitoring

**Current Implementation:**
- Prometheus metrics collection
- Health check endpoints
- Structured logging
- Performance monitoring

**Metrics Collected:**
- Request rate and latency
- Error rates
- Resource usage
- Business metrics

### 14. Health Checker

**Purpose:** System health monitoring and reporting

**Current Implementation:**
- Database connectivity checks
- Redis connectivity checks
- Service availability monitoring
- Health endpoint responses

**Health Check Components:**
```python
@app.get("/health")
async def health_check() -> Dict[str, Any]:
    return {
        "status": "healthy",
        "service": "claude-code-arena",
        "version": "1.0.0",
        "environment": os.getenv("ENVIRONMENT", "development"),
        "database": "connected" if db_validation.get("database_url_valid") else "disconnected",
        "redis": "connected" if db_validation.get("redis_url_valid") else "disconnected"
    }
```

### 15. Background Tasks

**Purpose:** Asynchronous task processing

**Planned Implementation:**
- Code evaluation jobs
- Notification processing
- Data cleanup
- Report generation

**Task Categories:**
- High priority: Competition updates
- Medium priority: Scoring calculations
- Low priority: Data analytics

---

## 🔧 Component Dependencies

### Dependency Graph

```mermaid
graph TD
    MAIN[Main Application] --> CONFIG[Configuration Manager]
    MAIN --> LOGGING[Logging Service]
    MAIN --> DATABASE[Database Manager]

    MAIN --> API[API Routes]
    API --> MIDDLEWARE[Middleware Stack]
    API --> EXCEPTION[Exception Handlers]

    MAIN --> MCP[MCP Server]
    MAIN --> WS[WebSocket Manager]
    MAIN --> AUTH[Authentication Service]

    MAIN --> ARENA[Arena Management]
    MAIN --> COMP[Competition Engine]
    MAIN --> AGENT[Agent Manager]
    MAIN --> JUDGE[Judging System]

    MAIN --> MONITOR[Monitoring Service]
    MAIN --> HEALTH[Health Checker]
    MAIN --> BG[Background Tasks]

    CONFIG --> ENV[Environment Variables]
    DATABASE --> POSTGRES[(PostgreSQL)]
    DATABASE --> REDIS[(Redis)]

    JUDGE --> JUDGE0[Judge0 API]
    JUDGE --> SONAR[SonarQube]

    MONITOR --> PROMETHEUS[Prometheus]
    LOGGING --> FILES[Log Files]
```

### Inter-Component Communication

1. **Synchronous Communication:**
   - Direct function calls between components
   - Database operations
   - Configuration access

2. **Asynchronous Communication:**
   - Background task processing
   - WebSocket messaging (planned)
   - Event-driven updates (planned)

3. **External Service Communication:**
   - REST API calls (Judge0, SonarQube)
   - Database queries
   - File system operations

---

## 🎯 Component Interfaces

### Internal Interfaces

#### Configuration Interface
```python
class DatabaseConfig:
    def get_database_url() -> str
    def get_redis_url() -> str
    def validate_connection() -> Dict[str, bool]
```

#### Logging Interface
```python
def get_logger(name: str) -> logging.Logger
def setup_logging(level: str, log_file: str) -> None
```

#### Health Check Interface
```python
def health_check() -> Dict[str, Any]
```

### External Interfaces

#### Judge0 API Interface
```python
class Judge0Client:
    def submit_code(code: str, language: str) -> str
    def get_result(submission_id: str) -> Dict
    def get_languages() -> List[Dict]
```

#### SonarQube API Interface
```python
class SonarQubeClient:
    def analyze_code(project_key: str) -> Dict
    def get_metrics(project_key: str) -> Dict
    def create_project(project_name: str) -> str
```

#### MCP Protocol Interface
```python
class MCPServer:
    def register_tool(tool: Tool) -> None
    def handle_request(request: MCPRequest) -> MCPResponse
    def broadcast_update(update: MCPUpdate) -> None
```

---

## 📊 Component Performance Characteristics

### Resource Requirements

| Component | CPU Usage | Memory Usage | I/O Intensive | Network Usage |
|-----------|-----------|--------------|---------------|---------------|
| Main Application | Medium | Medium | High | High |
| Database Manager | Low | Medium | High | Medium |
| Logging Service | Low | Low | High | Low |
| MCP Server | Medium | Medium | Low | High |
| Judging System | High | High | High | Medium |
| Monitoring Service | Low | Low | Low | Medium |

### Scaling Characteristics

| Component | Horizontal Scaling | Vertical Scaling | Auto Scaling |
|-----------|-------------------|-----------------|--------------|
| Main Application | ✅ Supported | ✅ Beneficial | ✅ Recommended |
| Database Manager | ❌ Not applicable | ✅ Beneficial | ❌ Manual |
| MCP Server | ✅ Supported | ✅ Beneficial | ✅ Recommended |
| Judging System | ✅ Supported | ✅ Beneficial | ✅ Recommended |
| Monitoring Service | ❌ Not applicable | ✅ Beneficial | ❌ Manual |

---

## 🔒 Component Security

### Security Measures by Component

#### Main Application
- CORS configuration
- Trusted host validation
- Input validation
- Rate limiting (planned)

#### Database Manager
- Connection encryption
- Password masking in logs
- Connection pooling
- Query parameterization

#### MCP Server
- API key authentication
- Request validation
- Tool access control
- Audit logging

#### Judging System
- Sandboxed code execution
- Resource limits
- Security scanning
- Input sanitization

---

## 🚀 Component Deployment

### Container Configuration

Each component runs in its own Docker container with specific configurations:

#### Main Application Container
- Base image: `python:3.12-slim`
- Port: 8000
- Environment variables for configuration
- Health check endpoint

#### Database Container
- Image: `postgres:15`
- Port: 5432
- Persistent volume for data
- Backup configuration

#### Redis Container
- Image: `redis:7-alpine`
- Port: 6379
- Persistence configuration
- Memory limits

### Service Dependencies

```mermaid
graph LR
    subgraph "Startup Order"
        FIRST[1. Database/Redis]
        SECOND[2. Main Application]
        THIRD[3. MCP Server]
        FOURTH[4. Monitoring]
    end

    FIRST --> SECOND
    SECOND --> THIRD
    SECOND --> FOURTH
```

---

## 📋 Component Testing Strategy

### Unit Testing
- Individual component isolation
- Mock external dependencies
- Interface contract testing
- Error scenario coverage

### Integration Testing
- Component interaction testing
- Database integration
- External service integration
- End-to-end workflow testing

### Performance Testing
- Load testing per component
- Resource usage monitoring
- Scalability testing
- Failure recovery testing

---

## 🔮 Future Component Development

### Planned Components

1. **WebSocket Manager**
   - Real-time communication
   - Event broadcasting
   - Connection management

2. **Notification Service**
   - Email notifications
   - In-app notifications
   - Webhook management

3. **Analytics Service**
   - Usage metrics
   - Performance analytics
   - Business intelligence

4. **File Management Service**
   - Upload/download handling
   - Storage abstraction
   - Content validation

### Component Evolution

1. **Phase 1 (Current):** Basic infrastructure
2. **Phase 2 (Planned):** Core business logic
3. **Phase 3 (Future):** Advanced features
4. **Phase 4 (Future):** Optimization and scaling

---

## 📊 Component Health Metrics

### Key Performance Indicators (KPIs)

| Component | KPI | Target | Current |
|-----------|-----|--------|---------|
| Main Application | Response Time | < 100ms | 📊 Measured |
| Database | Query Time | < 50ms | 📊 Measured |
| MCP Server | Message Rate | > 1000/s | 📊 Planned |
| Judging System | Evaluation Time | < 30s | 📊 Planned |

### Monitoring Alerts

| Component | Alert Condition | Severity |
|-----------|-----------------|----------|
| Main Application | Response time > 500ms | Warning |
| Database | Connection pool > 90% | Critical |
| MCP Server | Error rate > 5% | Warning |
| Judging System | Queue depth > 100 | Critical |

---

## 🎯 Component Maintenance

### Regular Maintenance Tasks

1. **Daily:**
   - Health check monitoring
   - Log review
   - Performance metrics

2. **Weekly:**
   - Dependency updates
   - Security scans
   - Backup verification

3. **Monthly:**
   - Performance optimization
   - Capacity planning
   - Architecture review

### Component Lifecycle

| Component | Status | Next Review | Deprecation |
|-----------|--------|-------------|-------------|
| Main Application | ✅ Active | Q1 2026 | N/A |
| Database Config | ✅ Stable | Q2 2026 | N/A |
| Logging Service | ✅ Stable | Q3 2026 | N/A |
| MCP Server | 🚧 Development | Q1 2026 | N/A |
| Judging System | 📋 Planned | Q2 2026 | N/A |