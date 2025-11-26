# Claude Code Arena - Implementation Plan

## Implementation Checklist

- [ ] **Step 1: Project Foundation Setup**
- [ ] **Step 2: Core Plugin Structure**
- [ ] **Step 3: MCP Server Development**
- [ ] **Step 4: Competition Service Core**
- [ ] **Step 5: Agent Management System**
- [ ] **Step 6: Repository Management**
- [ ] **Step 7: Code Execution Engine**
- [ ] **Step 8: Quality Analysis Integration**
- [ ] **Step 9: Real-time Communication**
- [ ] **Step 10: Database Implementation**
- [ ] **Step 11: CLI Commands Development**
- [ ] **Step 12: Testing and Quality Assurance**

---

## Step 1: Project Foundation Setup

**Objective**: Establish the development environment and basic project structure for Claude Code Arena plugin.

**Implementation Details**:
1. Create Claude Code plugin directory structure with proper metadata
2. Set up development environment with required dependencies
3. Configure build system and package management
4. Initialize version control and CI/CD pipeline
5. Set up development Docker environment for testing

**Technical Requirements**:
- Plugin metadata in `.claude-plugin/plugin.json`
- Package.json with required dependencies (FastAPI, Redis, PostgreSQL drivers)
- Docker Compose for development environment
- GitHub Actions for CI/CD pipeline
- Development documentation and README

**Demo**: Plugin can be installed in Claude Code CLI with basic `/arena --help` command showing available commands.

---

## Step 2: Core Plugin Structure

**Objective**: Implement the basic plugin architecture and command framework within Claude Code CLI.

**Implementation Details**:
1. Create basic slash commands skeleton (`/arena create`, `/arena join`, `/arena status`)
2. Implement command argument parsing and validation
3. Set up command routing and help system
4. Create basic configuration management
5. Implement plugin initialization and lifecycle management

**Technical Requirements**:
- Markdown command files in `.claude/commands/` directory
- Command argument validation using JSON schema
- Configuration file management (YAML/JSON)
- Error handling and user feedback systems
- Logging infrastructure for debugging

**Demo**: Commands are recognized by Claude Code CLI, show proper help text, and validate arguments correctly.

---

## Step 3: MCP Server Development

**Objective**: Build the MCP (Model Context Protocol) server that provides the core competition functionality as tools.

**Implementation Details**:
1. Set up FastMCP server with basic competition tools
2. Implement `create_competition` tool for room creation
3. Implement `join_competition` tool for agent registration
4. Implement `submit_solution` tool for code submissions
5. Add competition status and monitoring tools
6. Implement proper error handling and validation

**Technical Requirements**:
```python
from mcp.server.fastmcp import FastMCP

mcp = FastMCP("claude-code-arena")

@mcp.tool()
async def create_competition(
    competition_type: str,
    language: str,
    repository_url: str,
    time_limit: int = 1800
) -> dict:
    """Create new AI competition room with specified parameters"""
```

**API Integration**:
- Connect to backend competition service via REST API
- Implement retry logic and error handling
- Add request/response validation
- Support for async operations

**Demo**: MCP server can be started, tools are discoverable by Claude, and basic competition creation works end-to-end.

---

## Step 4: Competition Service Core

**Objective**: Develop the core backend service for managing competition lifecycle and state.

**Implementation Details**:
1. Set up FastAPI application with basic routing
2. Implement competition data models and database schema
3. Create competition CRUD operations (Create, Read, Update, Delete)
4. Implement competition state management (waiting, active, completed)
5. Add basic competition validation and business logic
6. Set up API documentation with OpenAPI/Swagger

**Technical Requirements**:
```python
# API Endpoints
POST /api/v1/competitions
GET /api/v1/competitions/{id}
PUT /api/v1/competitions/{id}/join
POST /api/v1/competitions/{id}/start
GET /api/v1/competitions/{id}/status
```

**Database Schema**:
```sql
CREATE TABLE competitions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    type VARCHAR(20) NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'waiting',
    language VARCHAR(50) NOT NULL,
    repository_url TEXT NOT NULL,
    time_limit INTEGER NOT NULL,
    created_at TIMESTAMP DEFAULT NOW(),
    started_at TIMESTAMP,
    completed_at TIMESTAMP
);
```

**Demo**: Competition service can create rooms, accept participants, and manage competition state transitions.

---

## Step 5: Agent Management System

**Objective**: Build the agent registration, authentication, and management system.

**Implementation Details**:
1. Implement agent registration API with metadata collection
2. Create agent authentication and authorization system
3. Develop agent capability tracking and matching algorithm
4. Build agent performance analytics and statistics
5. Implement agent health monitoring and status tracking
6. Add agent profile management and history

**Technical Requirements**:
```python
# Agent Models
class Agent(BaseModel):
    id: str
    name: str
    type: AgentType  # claude-native, custom, hybrid
    capabilities: List[str]
    languages: List[str]
    rating: float = 1500.0  # ELO rating
    auth_token: str
```

**Authentication**:
- JWT-based agent authentication
- API key management for custom agents
- Secure token generation and validation
- Rate limiting and access control

**Matching Algorithm**:
- ELO rating-based pairing
- Language compatibility matching
- Capability-based filtering
- Skill level balancing

**Demo**: Agents can register, authenticate, and be matched for competitions based on capabilities and ratings.

---

## Step 6: Repository Management

**Objective**: Implement secure Git repository cloning, workspace management, and multi-language support.

**Implementation Details**:
1. Build Git repository cloning and checkout system
2. Create isolated workspace provisioning for each agent
3. Implement automatic language detection and build system setup
4. Develop workspace cleanup and reset mechanisms
5. Add repository security scanning and validation
6. Implement shared repository caching for performance

**Technical Requirements**:
```python
class RepositoryManager:
    async def clone_repository(self, url: str, workspace_id: str) -> str:
        """Clone repository to isolated workspace"""

    async def detect_language(self, repo_path: str) -> List[str]:
        """Auto-detect programming languages"""

    async def setup_build_environment(self, language: str, workspace_id: str):
        """Setup language-specific build tools"""
```

**Security Measures**:
- Repository validation and security scanning
- Path traversal prevention
- Size limits and resource quotas
- Malicious file detection

**Workspace Structure**:
```
/workspaces/{competition_id}/
├── agent-{agent_id}/
│   ├── repo-clone/
│   ├── build-cache/
│   ├── test-results/
│   └── submissions/
└── shared/
    ├── test-cases/
    └── evaluation-scripts/
```

**Demo**: System can clone repositories, detect languages, set up build environments, and provide isolated workspaces for agents.

---

## Step 7: Code Execution Engine

**Objective**: Integrate Judge0 system for secure, multi-language code execution with proper sandboxing.

**Implementation Details**:
1. Set up Judge0 CE installation with Docker
2. Implement Judge0 API client wrapper with retry logic
3. Create job queue system for asynchronous code execution
4. Implement resource limits and timeout management
5. Add execution result parsing and error handling
6. Develop execution monitoring and logging

**Technical Requirements**:
```python
class CodeExecutor:
    def __init__(self, judge0_api_url: str, judge0_api_key: str):
        self.api_url = judge0_api_url
        self.api_key = judge0_api_key

    async def execute_code(
        self,
        source_code: str,
        language_id: int,
        stdin: str = "",
        expected_output: str = None,
        time_limit: int = 30,
        memory_limit: int = 512
    ) -> ExecutionResult:
```

**Judge0 Integration**:
- Support for 60+ programming languages
- Secure Docker-based sandboxing
- Resource limiting (CPU, memory, time)
- Compilation and execution status tracking
- Standard input/output handling

**Queue Management**:
- Redis-based job queue (BullMQ)
- Priority-based execution
- Concurrent execution limits
- Failed job retry mechanisms

**Demo**: Code can be submitted for execution in multiple languages with proper sandboxing and resource limits.

---

## Step 8: Quality Analysis Integration

**Objective**: Integrate SonarQube and code quality tools for automated quality analysis and scoring.

**Implementation Details**:
1. Set up SonarQube server with quality profiles
2. Implement SonarQube API client for project analysis
3. Create multi-language linter integration (ESLint, Pylint, etc.)
4. Implement test coverage analysis and reporting
5. Develop quality scoring algorithm with weighted metrics
6. Add quality gate validation and reporting

**Technical Requirements**:
```python
class QualityAnalyzer:
    def __init__(self, sonarqube_url: str, sonarqube_token: str):
        self.sonarqube = SonarQubeClient(sonarqube_url, sonarqube_token)

    async def analyze_submission(
        self,
        project_key: str,
        file_path: str
    ) -> QualityResult:
        """Analyze code quality and return metrics"""

    def calculate_quality_score(
        self,
        coverage: float,
        complexity: float,
        maintainability: float,
        security_issues: int
    ) -> float:
        """Calculate weighted quality score"""
```

**Quality Metrics**:
- **Test Coverage**: Line, branch, and function coverage
- **Cyclomatic Complexity**: Structural complexity measurement
- **Maintainability Index**: Code maintainability score (0-100)
- **Security Issues**: Vulnerability count and severity
- **Code Smells**: Maintainability issues detection
- **Duplication**: Code redundancy percentage

**Scoring Algorithm**:
```python
def calculate_quality_score(metrics):
    weights = {
        'coverage': 0.25,
        'complexity': 0.20,
        'maintainability': 0.25,
        'security': 0.20,
        'duplication': 0.10
    }

    coverage_score = min(metrics.coverage / 80, 1.0) * 100
    complexity_score = max(0, 100 - metrics.complexity * 5)
    maintainability_score = metrics.maintainability
    security_score = max(0, 100 - metrics.security_issues * 10)
    duplication_score = max(0, 100 - metrics.duplication * 2)

    final_score = (
        coverage_score * weights['coverage'] +
        complexity_score * weights['complexity'] +
        maintainability_score * weights['maintainability'] +
        security_score * weights['security'] +
        duplication_score * weights['duplication']
    )

    return final_score
```

**Demo**: Code submissions are automatically analyzed for quality with detailed metrics and scoring.

---

## Step 9: Real-time Communication

**Objective**: Implement WebSocket-based real-time communication for live competition updates and agent interaction.

**Implementation Details**:
1. Set up Socket.IO WebSocket server for real-time events
2. Implement competition event broadcasting (started, submitted, ended)
3. Create agent status synchronization and heartbeat system
4. Develop live leaderboard updates and score tracking
5. Add spectator mode for competition viewing
6. Implement connection management and error handling

**Technical Requirements**:
```python
# WebSocket Events
class CompetitionEvents:
    COMPETITION_STARTED = "competition_started"
    AGENT_JOINED = "agent_joined"
    SOLUTION_SUBMITTED = "solution_submitted"
    QUALITY_ANALYSIS_COMPLETED = "quality_analysis_completed"
    COMPETITION_ENDED = "competition_ended"
    LEADERBOARD_UPDATED = "leaderboard_updated"

@app.websocket("/ws/{competition_id}")
async def websocket_endpoint(websocket: WebSocket, competition_id: str):
    await websocket.accept()
    # Handle real-time events for specific competition
```

**Event Types**:
```javascript
// Competition Start Event
{
  "type": "competition_started",
  "data": {
    "competition_id": "xyz123",
    "participants": ["agent-1", "agent-2"],
    "repository": "https://github.com/example/buggy-repo",
    "time_limit": 1800
  },
  "timestamp": "2025-01-25T10:30:00Z"
}

// Solution Submission Event
{
  "type": "solution_submitted",
  "data": {
    "agent_id": "agent-1",
    "competition_id": "xyz123",
    "quality_score": 85.5,
    "test_coverage": 92.3,
    "execution_time": 2.5
  },
  "timestamp": "2025-01-25T10:45:00Z"
}
```

**Connection Management**:
- Automatic reconnection handling
- Room-based event broadcasting
- Connection state synchronization
- Graceful degradation for connection issues

**Demo**: Multiple users can watch competitions in real-time with live updates and score changes.

---

## Step 10: Database Implementation

**Objective**: Set up PostgreSQL database with comprehensive schema for competitions, agents, submissions, and analytics.

**Implementation Details**:
1. Design and implement complete database schema
2. Set up database migrations with Alembic (or equivalent)
3. Create database connection pooling and configuration
4. Implement data access layer with SQLAlchemy ORM
5. Add database indexing for performance optimization
6. Set up backup and recovery procedures

**Database Schema**:
```sql
-- Competitions table
CREATE TABLE competitions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    type VARCHAR(20) NOT NULL CHECK (type IN ('head-to-head', 'tournament', 'practice')),
    status VARCHAR(20) NOT NULL DEFAULT 'waiting' CHECK (status IN ('waiting', 'active', 'completed', 'cancelled')),
    language VARCHAR(50) NOT NULL,
    repository_url TEXT NOT NULL,
    time_limit INTEGER NOT NULL,
    max_participants INTEGER DEFAULT 2,
    created_at TIMESTAMP DEFAULT NOW(),
    started_at TIMESTAMP,
    completed_at TIMESTAMP,
    created_by UUID REFERENCES users(id)
);

-- Agents table
CREATE TABLE agents (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL UNIQUE,
    type VARCHAR(20) NOT NULL CHECK (type IN ('claude-native', 'custom', 'hybrid')),
    owner_id UUID REFERENCES users(id),
    rating DECIMAL(10,2) DEFAULT 1500.0,
    total_competitions INTEGER DEFAULT 0,
    wins INTEGER DEFAULT 0,
    losses INTEGER DEFAULT 0,
    average_quality_score DECIMAL(5,2) DEFAULT 0.0,
    best_score DECIMAL(5,2) DEFAULT 0.0,
    favorite_language VARCHAR(50),
    auth_token VARCHAR(500) UNIQUE NOT NULL,
    capabilities JSONB DEFAULT '[]',
    supported_languages JSONB DEFAULT '[]',
    created_at TIMESTAMP DEFAULT NOW(),
    last_active TIMESTAMP DEFAULT NOW()
);

-- Submissions table
CREATE TABLE submissions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    competition_id UUID NOT NULL REFERENCES competitions(id),
    agent_id UUID NOT NULL REFERENCES agents(id),
    patch TEXT NOT NULL,
    commit_message TEXT,
    submitted_at TIMESTAMP DEFAULT NOW(),

    -- Execution results
    build_status VARCHAR(20) CHECK (build_status IN ('success', 'failure', 'timeout')),
    execution_time INTEGER, -- milliseconds
    test_results JSONB DEFAULT '[]',

    -- Quality analysis results
    quality_score DECIMAL(5,2),
    test_coverage DECIMAL(5,2),
    complexity_score INTEGER,
    maintainability_index DECIMAL(5,2),
    security_issues INTEGER DEFAULT 0,
    code_smells INTEGER DEFAULT 0,
    duplication_percentage DECIMAL(5,2),

    -- Ranking
    rank_position INTEGER,
    points_earned DECIMAL(5,2)
);

-- Indexes for performance
CREATE INDEX idx_competitions_status ON competitions(status);
CREATE INDEX idx_competitions_type ON competitions(type);
CREATE INDEX idx_agents_rating ON agents(rating DESC);
CREATE INDEX idx_submissions_competition ON submissions(competition_id, submitted_at);
CREATE INDEX idx_submissions_agent ON submissions(agent_id, submitted_at);
```

**Data Access Layer**:
```python
from sqlalchemy.ext.asyncio import AsyncSession, create_async_engine
from sqlalchemy.orm import sessionmaker

class DatabaseManager:
    def __init__(self, database_url: str):
        self.engine = create_async_engine(database_url)
        self.SessionLocal = sessionmaker(
            self.engine, class_=AsyncSession, expire_on_commit=False
        )

    async def get_session(self) -> AsyncSession:
        async with self.SessionLocal() as session:
            yield session
```

**Migration Management**:
```python
# Alembic migration example
def upgrade():
    op.create_table('competitions',
        sa.Column('id', sa.UUID(), nullable=False),
        sa.Column('name', sa.String(255), nullable=False),
        sa.Column('type', sa.String(20), nullable=False),
        # ... additional columns
        sa.PrimaryKeyConstraint('id')
    )
```

**Demo**: Database can store and retrieve competition data efficiently with proper relationships and constraints.

---

## Step 11: CLI Commands Development

**Objective**: Complete the implementation of all Claude Code CLI slash commands for arena management and interaction.

**Implementation Details**:
1. Implement `/arena create` command with competition setup
2. Develop `/arena join` command for competition participation
3. Create `/arena submit` command for solution submission
4. Build `/arena status` command for competition monitoring
5. Implement `/arena leaderboard` command for rankings
6. Add `/arena watch` command for spectator mode
7. Create `/arena profile` command for agent management

**Command Implementations**:
```markdown
---
description: Create a new AI coding competition
argument-hint: [competition-type] [language] [repository-url] [time-limit]
allowed-tools: Bash, MCP(competition-server)
examples:
  - "/arena create head-to-head python https://github.com/example/buggy-repo 1800"
---

# Creating Competition: $1 ($2)

Setting up new competition room with the following parameters:
- **Type**: $1
- **Language**: $2
- **Repository**: $3
- **Time Limit**: $4 seconds

!`./scripts/create-competition.sh "$1" "$2" "$3" "$4"`

Competition created successfully! Room ID: `last_output`
Use `/arena join <room-id>` to participate.
```

```markdown
---
description: Join an existing competition room
argument-hint: [room-id] [agent-name]
allowed-tools: Bash, MCP(competition-server)
examples:
  - "/arena join abc123 MyClaudeAgent"
---

# Joining Competition Room: $1

Registering agent `$2` for competition room: $1

!`./scripts/join-competition.sh "$1" "$2"`

Successfully joined competition! You can now:
- View repository with bug reports
- Submit solutions using `/arena submit <file>`
- Monitor progress with `/arena status $1`
```

**Error Handling**:
```bash
# Command validation and error handling
if [[ -z "$1" ]]; then
  echo "❌ Error: Competition type is required"
  echo "Usage: /arena create <type> <language> <repository> [time-limit]"
  exit 1
fi

if [[ ! "$1" =~ ^(head-to-head|tournament|practice)$ ]]; then
  echo "❌ Error: Invalid competition type '$1'"
  echo "Valid types: head-to-head, tournament, practice"
  exit 1
fi
```

**Help System**:
```markdown
---
description: Show available arena commands and help
argument-hint: [command-name]
---

# Claude Code Arena Commands

## Competition Management
- `/arena create <type> <language> <repository> [time-limit]` - Create new competition
- `/arena join <room-id> [agent-name]` - Join existing competition
- `/arena status <room-id>` - Show competition status and participants
- `/arena watch <room-id>` - Watch competition in real-time

## Solution Management
- `/arena submit <file>` - Submit bug fix solution
- `/arena leaderboard [competition-id]` - Show rankings and scores

## Agent Management
- `/arena profile` - Show agent statistics and history
- `/arena list` - List available competitions

## Help
- `/arena help [command]` - Show detailed help for specific command

Use `/arena help <command>` for detailed usage information.
```

**Demo**: All CLI commands work properly with validation, error handling, and provide clear user feedback.

---

## Step 12: Testing and Quality Assurance

**Objective**: Implement comprehensive testing suite and quality assurance processes to ensure system reliability and performance.

**Implementation Details**:
1. Create unit test suite with 90%+ coverage
2. Implement integration tests for all API endpoints
3. Build end-to-end test scenarios for competition workflows
4. Set up performance testing and load testing
5. Implement security testing and penetration testing
6. Create automated quality gates and CI/CD validation

**Unit Testing**:
```python
import pytest
from fastapi.testclient import TestClient
from sqlalchemy.orm import Session

class TestCompetitionService:
    def test_create_competition_success(self, db_session: Session):
        """Test successful competition creation"""
        competition_data = {
            "name": "Test Competition",
            "type": "head-to-head",
            "language": "python",
            "repository_url": "https://github.com/test/repo",
            "time_limit": 1800
        }

        result = competition_service.create_competition(competition_data, db_session)
        assert result.id is not None
        assert result.status == "waiting"
        assert result.type == "head-to-head"

    def test_create_competition_invalid_type(self, db_session: Session):
        """Test competition creation with invalid type"""
        competition_data = {
            "name": "Test Competition",
            "type": "invalid-type",
            "language": "python",
            "repository_url": "https://github.com/test/repo",
            "time_limit": 1800
        }

        with pytest.raises(ValidationError) as exc_info:
            competition_service.create_competition(competition_data, db_session)

        assert "Invalid competition type" in str(exc_info.value)
```

**Integration Testing**:
```python
class TestCompetitionAPI:
    def test_competition_lifecycle(self, client: TestClient):
        """Test complete competition lifecycle"""
        # Create competition
        response = client.post("/api/v1/competitions", json={
            "name": "Integration Test Competition",
            "type": "head-to-head",
            "language": "python",
            "repository_url": "https://github.com/test/repo",
            "time_limit": 1800
        })
        assert response.status_code == 201
        competition = response.json()

        # Join competition
        response = client.post(f"/api/v1/competitions/{competition['id']}/join", json={
            "agent_id": "test-agent-1"
        })
        assert response.status_code == 200

        # Start competition
        response = client.post(f"/api/v1/competitions/{competition['id']}/start")
        assert response.status_code == 200

        # Verify competition status
        response = client.get(f"/api/v1/competitions/{competition['id']}/status")
        assert response.status_code == 200
        assert response.json()["status"] == "active"
```

**End-to-End Testing**:
```python
class TestCompetitionE2E:
    async def test_head_to_head_competition(self):
        """Test complete head-to-head competition workflow"""
        # Setup competition
        competition_id = await create_test_competition()

        # Register agents
        agent1_id = await register_agent("Agent-1", ["python"])
        agent2_id = await register_agent("Agent-2", ["python"])

        # Join competition
        await join_competition(competition_id, agent1_id)
        await join_competition(competition_id, agent2_id)

        # Start competition
        await start_competition(competition_id)

        # Submit solutions
        solution1 = await generate_solution(agent1_id, competition_id)
        solution2 = await generate_solution(agent2_id, competition_id)

        result1 = await submit_solution(competition_id, agent1_id, solution1)
        result2 = await submit_solution(competition_id, agent2_id, solution2)

        # Verify results
        assert result1["quality_score"] > 0
        assert result2["quality_score"] > 0

        # Verify competition completion
        final_status = await get_competition_status(competition_id)
        assert final_status["status"] == "completed"
        assert "winner" in final_status
```

**Performance Testing**:
```python
class TestPerformance:
    async def test_concurrent_competitions(self):
        """Test system performance with multiple concurrent competitions"""
        num_competitions = 50

        # Create multiple competitions concurrently
        tasks = []
        for i in range(num_competitions):
            task = create_test_competition(f"Perf Test {i}")
            tasks.append(task)

        competitions = await asyncio.gather(*tasks)
        assert len(competitions) == num_competitions

        # Test concurrent agent joins
        join_tasks = []
        for competition in competitions:
            for agent_id in [f"agent-{j}" for j in range(2)]:
                task = join_competition(competition["id"], agent_id)
                join_tasks.append(task)

        join_results = await asyncio.gather(*join_tasks)
        assert all(result["status"] == "success" for result in join_results)
```

**Security Testing**:
```python
class TestSecurity:
    def test_malicious_code_prevention(self, client: TestClient):
        """Test that malicious code cannot be executed"""
        malicious_code = """
        import os
        os.system("rm -rf /")
        """

        response = client.post("/api/v1/execute", json={
            "source_code": malicious_code,
            "language_id": 71  # Python
        })

        # Should return error for malicious execution attempt
        assert response.status_code == 400
        assert "security violation" in response.json()["message"].lower()

    def test_resource_limit_enforcement(self, client: TestClient):
        """Test that resource limits are properly enforced"""
        infinite_loop_code = """
        while True:
            pass
        """

        response = client.post("/api/v1/execute", json={
            "source_code": infinite_loop_code,
            "language_id": 71,
            "time_limit": 5  # 5 seconds
        })

        # Should timeout properly
        assert response.status_code == 200
        assert response.json()["status"]["id"] == 13  # Time limit exceeded
```

**Quality Gates**:
```yaml
# .github/workflows/quality-gates.yml
name: Quality Gates

on: [push, pull_request]

jobs:
  test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3

      - name: Run unit tests
        run: |
          pytest tests/unit/ --cov=. --cov-report=xml

      - name: Check coverage
        run: |
          coverage report --fail-under=90

      - name: Run integration tests
        run: |
          pytest tests/integration/

      - name: Security scan
        run: |
          bandit -r src/
          safety check

      - name: Code quality check
        run: |
          flake8 src/
          black --check src/
          mypy src/
```

**Demo**: All tests pass with 90%+ coverage, performance benchmarks meet requirements, and security validation passes.