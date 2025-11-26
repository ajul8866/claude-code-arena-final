# Claude Code Arena - Dependencies Documentation

**Purpose:** Comprehensive documentation of external dependencies, libraries, services, and their usage throughout the Claude Code Arena system.

**Last Updated:** November 25, 2025

---

## 📦 Dependencies Overview

Claude Code Arena utilizes a carefully curated set of dependencies organized by category and purpose. The system follows semantic versioning and maintains strict compatibility requirements.

```mermaid
graph TB
    subgraph "Python Dependencies"
        WEB[Web Framework]
        DB[Database & ORM]
        CACHE[Cache & Queue]
        AUTH[Authentication]
        VALID[Validation & Serialization]
        LOG[Logging]
        TEST[Testing]
        QUAL[Code Quality]
        MONITOR[Monitoring]
    end

    subgraph "Node.js Dependencies"
        BUILD[Build Tools]
        LINT[Linting & Formatting]
        SCRIPT[Development Scripts]
        MONITOR_NODE[Monitoring Tools]
    end

    subgraph "External Services"
        JUDGE0[Judge0<br/>Code Execution]
        SONAR[SonarQube<br/>Code Quality]
        PROMETHEUS[Prometheus<br/>Metrics]
        REDIS_EXT[Redis<br/>External Service]
        POSTGRES_EXT[PostgreSQL<br/>External Service]
    end

    subgraph "Infrastructure"
        DOCKER[Docker]
        NGINX[Nginx]
        GRAFANA[Grafana]
        CLOUD[Cloud Services]
    end

    WEB --> FASTAPI
    DB --> SQLALCHEMY
    CACHE --> REDIS_LIB
    AUTH --> JOSE
    VALID --> PYDANTIC
    LOG --> LOGGING
    TEST --> PYTEST
    QUAL --> BLACK
    MONITOR --> PROM_CLIENT

    BUILD --> NPM
    LINT --> ESLINT
    SCRIPT --> CONCURRENTLY
    MONITOR_NODE --> NODEMON

    FASTAPI --> JUDGE0
    MONITOR --> PROMETHEUS
    CACHE --> REDIS_EXT
    DB --> POSTGRES_EXT
    MONITOR --> GRAFANA
```

---

## 🐍 Python Dependencies

### Core Framework Dependencies

#### FastAPI & ASGI Stack
```python
# FastAPI core framework
fastapi>=0.104.1,<0.105.0
uvicorn[standard]>=0.24.0,<0.25.0

# ASGI support
websockets>=12.0,<13.0
starlette>=0.27.0,<0.28.0
```

**Usage Examples:**
```python
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.middleware.trustedhost import TrustedHostMiddleware
import uvicorn

# Application initialization
app = FastAPI(
    title="Claude Code Arena",
    description="AI coding competition platform API",
    version="1.0.0"
)

# Middleware configuration
app.add_middleware(
    CORSMiddleware,
    allow_origins=["http://localhost:3000"],
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "DELETE"],
    allow_headers=["*"]
)

# Server startup
if __name__ == "__main__":
    uvicorn.run(app, host="0.0.0.0", port=8000)
```

#### Data Validation and Serialization
```python
# Pydantic for data validation
pydantic>=2.5.0,<3.0.0
pydantic-settings>=2.1.0,<3.0.0
email-validator>=2.1.0,<3.0.0

# JSON schema validation
jsonschema>=4.20.0,<5.0.0
```

**Usage Examples:**
```python
from pydantic import BaseModel, Field, EmailStr
from pydantic_settings import BaseSettings
from typing import Optional, List
from datetime import datetime

# Data models
class CompetitionCreate(BaseModel):
    name: str = Field(..., min_length=5, max_length=200)
    description: Optional[str] = None
    rules: dict = Field(default_factory=dict)
    max_participants: int = Field(default=100, ge=2, le=1000)

# Settings management
class Settings(BaseSettings):
    database_url: str
    redis_url: str
    secret_key: str
    debug: bool = False

    class Config:
        env_file = ".env"

settings = Settings()
```

### Database Dependencies

#### SQLAlchemy ORM
```python
# Database ORM
sqlalchemy>=2.0.23,<2.1.0
alembic>=1.12.1,<2.0.0

# PostgreSQL driver
psycopg2-binary>=2.9.9,<3.0.0
```

**Usage Examples:**
```python
from sqlalchemy import create_engine, Column, String, Integer, DateTime
from sqlalchemy.ext.declarative import declarative_base
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import QueuePool

# Database configuration
engine = create_engine(
    settings.database_url,
    poolclass=QueuePool,
    pool_size=10,
    max_overflow=20,
    pool_pre_ping=True
)

SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base = declarative_base()

# Model definition
class Competition(Base):
    __tablename__ = "competitions"

    id = Column(String, primary_key=True)
    name = Column(String(200), nullable=False)
    description = Column(String)
    created_at = Column(DateTime, default=datetime.utcnow)
```

#### Redis Client
```python
# Redis client
redis>=5.0.1,<6.0.0
```

**Usage Examples:**
```python
import redis
from typing import Optional, Dict, Any

class RedisManager:
    def __init__(self, redis_url: str):
        self.redis_client = redis.from_url(redis_url, decode_responses=True)

    async def set_cache(self, key: str, value: str, ttl: int = 3600):
        """Set cache with TTL."""
        return await self.redis_client.setex(key, ttl, value)

    async def get_cache(self, key: str) -> Optional[str]:
        """Get cache value."""
        return await self.redis_client.get(key)

    async def delete_cache(self, key: str):
        """Delete cache key."""
        return await self.redis_client.delete(key)

# Leaderboard caching
async def update_leaderboard(competition_id: str, leaderboard_data: list):
    redis_manager = RedisManager(settings.redis_url)
    await redis_manager.set_cache(
        f"competition:{competition_id}:leaderboard",
        json.dumps(leaderboard_data),
        ttl=300  # 5 minutes
    )
```

### Authentication and Security

#### JWT and Password Handling
```python
# JWT handling
python-jose[cryptography]>=3.3.0,<4.0.0

# Password hashing
passlib[bcrypt]>=1.7.4,<2.0.0

# File upload handling
python-multipart>=0.0.6,<1.0.0
```

**Usage Examples:**
```python
from jose import JWTError, jwt
from passlib.context import CryptContext
from datetime import datetime, timedelta

# Password hashing
pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")

def hash_password(password: str) -> str:
    return pwd_context.hash(password)

def verify_password(plain_password: str, hashed_password: str) -> bool:
    return pwd_context.verify(plain_password, hashed_password)

# JWT handling
def create_access_token(data: dict, expires_delta: timedelta = None):
    to_encode = data.copy()
    if expires_delta:
        expire = datetime.utcnow() + expires_delta
    else:
        expire = datetime.utcnow() + timedelta(minutes=15)

    to_encode.update({"exp": expire})
    encoded_jwt = jwt.encode(to_encode, settings.secret_key, algorithm=settings.algorithm)
    return encoded_jwt
```

### HTTP Client and Utilities

#### HTTP Client
```python
# HTTP client
httpx>=0.25.2,<1.0.0

# File handling
aiofiles>=23.2.1,<24.0.0

# Date utilities
python-dateutil>=2.8.2,<3.0.0
```

**Usage Examples:**
```python
import httpx
from typing import Dict, Any

class Judge0Client:
    def __init__(self, api_url: str, api_key: str):
        self.api_url = api_url.rstrip('/')
        self.api_key = api_key
        self.headers = {
            "X-RapidAPI-Key": self.api_key,
            "Content-Type": "application/json"
        }

    async def submit_code(self, source_code: str, language_id: int) -> Dict[str, Any]:
        """Submit code to Judge0 for execution."""
        payload = {
            "source_code": source_code,
            "language_id": language_id,
            "stdin": "",
            "expected_output": "",
            "max_time": 5,
            "max_memory": 128000
        }

        async with httpx.AsyncClient() as client:
            response = await client.post(
                f"{self.api_url}/submissions",
                headers=self.headers,
                json=payload
            )
            response.raise_for_status()
            return response.json()

    async def get_result(self, token: str) -> Dict[str, Any]:
        """Get execution result from Judge0."""
        async with httpx.AsyncClient() as client:
            response = await client.get(
                f"{self.api_url}/submissions/{token}",
                headers=self.headers
            )
            response.raise_for_status()
            return response.json()
```

### CLI and Rich Output

#### Command Line Interface
```python
# CLI framework
typer>=0.9.0,<1.0.0

# Rich terminal output
rich>=13.7.0,<14.0.0
```

**Usage Examples:**
```python
import typer
from rich.console import Console
from rich.table import Table
from typing import Optional

app = typer.Typer()
console = Console()

@app.command()
def competitions(
    status: Optional[str] = typer.Option(None, "--status", help="Filter by status")
):
    """List competitions."""
    # Create table
    table = Table(title="Competitions")
    table.add_column("ID", style="cyan")
    table.add_column("Name", style="magenta")
    table.add_column("Status", style="green")
    table.add_column("Participants", justify="right")

    # Add rows
    for comp in get_competitions(status=status):
        table.add_row(comp.id, comp.name, comp.status, str(comp.participants))

    console.print(table)

if __name__ == "__main__":
    app()
```

### Logging and Monitoring

#### Structured Logging
```python
# JSON logging
python-json-logger>=2.0.7,<3.0.0

# Monitoring metrics
prometheus-client>=0.19.0,<1.0.0
```

**Usage Examples:**
```python
import logging
from pythonjsonlogger import jsonlogger
from prometheus_client import Counter, Histogram, start_http_server

# JSON logging setup
def setup_logging():
    logHandler = logging.StreamHandler()
    formatter = jsonlogger.JsonFormatter(
        fmt='%(asctime)s %(name)s %(levelname)s %(message)s'
    )
    logHandler.setFormatter(formatter)
    logger = logging.getLogger()
    logger.addHandler(logHandler)
    logger.setLevel(logging.INFO)

# Prometheus metrics
REQUEST_COUNT = Counter('http_requests_total', 'Total HTTP requests', ['method', 'endpoint'])
REQUEST_DURATION = Histogram('http_request_duration_seconds', 'HTTP request duration')

# Metrics middleware
from fastapi import Request
@app.middleware("http")
async def metrics_middleware(request: Request, call_next):
    start_time = time.time()
    response = await call_next(request)
    duration = time.time() - start_time

    REQUEST_COUNT.labels(method=request.method, endpoint=request.url.path).inc()
    REQUEST_DURATION.observe(duration)

    return response
```

### Development and Testing Dependencies

#### Testing Framework
```python
# Core testing framework
pytest>=7.4.3,<8.0.0
pytest-asyncio>=0.21.1,<1.0.0
pytest-cov>=4.1.0,<5.0.0
pytest-mock>=3.12.0,<4.0.0

# Test watchers
pytest-watch>=4.2.0,<5.0.0
```

**Usage Examples:**
```python
import pytest
from unittest.mock import AsyncMock, patch
from fastapi.testclient import TestClient
from sqlalchemy.orm import Session

# Test fixtures
@pytest.fixture
def db_session():
    """Create test database session."""
    # Setup test database
    engine = create_engine("sqlite:///:memory:")
    Base.metadata.create_all(engine)
    SessionLocal = sessionmaker(bind=engine)
    session = SessionLocal()
    yield session
    session.close()

@pytest.fixture
def client():
    """Create test client."""
    return TestClient(app)

# Unit tests
class TestCompetitionService:
    def test_create_competition_success(self, db_session: Session):
        """Test successful competition creation."""
        service = CompetitionService(db_session)
        competition_data = {
            "name": "Test Competition",
            "description": "Test Description"
        }

        result = service.create_competition(competition_data)

        assert result.name == "Test Competition"
        assert result.description == "Test Description"
        assert result.status == "created"

    async def test_submit_code_to_judge0(self):
        """Test code submission to Judge0."""
        with patch('httpx.AsyncClient.post') as mock_post:
            mock_post.return_value.json.return_value = {"token": "test_token"}
            mock_post.return_value.raise_for_status.return_value = None

            judge0_client = Judge0Client("http://localhost:2358", "test_key")
            result = await judge0_client.submit_code("print('hello')", 71)

            assert "token" in result
            assert result["token"] == "test_token"
```

#### Code Quality Tools
```python
# Code formatting
black>=23.11.0,<24.0.0

# Linting
flake8>=6.1.0,<7.0.0
mypy>=1.7.1,<2.0.0

# Security scanning
bandit>=1.7.5,<2.0.0
safety>=2.3.5,<3.0.0

# Pre-commit hooks
pre-commit>=3.5.0,<4.0.0
```

**Configuration Files:**

**pyproject.toml**
```toml
[tool.black]
line-length = 88
target-version = ['py312']
include = '\.pyi?$'
extend-exclude = '''
/(
  migrations
)/
'''

[tool.mypy]
python_version = "3.12"
warn_return_any = true
warn_unused_configs = true
disallow_untyped_defs = true

[tool.pytest.ini_options]
minversion = "7.0"
addopts = "-ra -q --strict-markers --cov=src --cov-report=term-missing"
testpaths = ["tests"]
asyncio_mode = "auto"
```

**.flake8**
```ini
[flake8]
max-line-length = 88
extend-ignore = E203, W503
exclude =
    .git,
    __pycache__,
    migrations,
    .venv,
    build,
    dist
per-file-ignores =
    __init__.py:F401
```

### Build and Packaging

#### Build Tools
```python
# Build system
build>=1.0.3,<2.0.0
setuptools>=69.0.0,<70.0.0
wheel>=0.42.0,<1.0.0
```

**setup.py**
```python
from setuptools import setup, find_packages

setup(
    name="claude-code-arena",
    version="1.0.0",
    description="AI coding competition platform",
    long_description=open("README.md").read(),
    long_description_content_type="text/markdown",
    author="Claude Code Arena Team",
    author_email="team@claude-code-arena.com",
    url="https://github.com/claude-code-arena/claude-code-arena",
    packages=find_packages(where="src"),
    package_dir={"": "src"},
    python_requires=">=3.11",
    install_requires=[
        "fastapi>=0.104.1,<0.105.0",
        "uvicorn[standard]>=0.24.0,<0.25.0",
        # ... other dependencies
    ],
    extras_require={
        "dev": [
            "pytest>=7.4.3,<8.0.0",
            "black>=23.11.0,<24.0.0",
            "flake8>=6.1.0,<7.0.0",
            # ... other dev dependencies
        ]
    },
    classifiers=[
        "Development Status :: 4 - Beta",
        "Intended Audience :: Developers",
        "License :: OSI Approved :: MIT License",
        "Programming Language :: Python :: 3",
        "Programming Language :: Python :: 3.11",
        "Programming Language :: Python :: 3.12",
    ],
)
```

---

## 📦 Node.js Dependencies

### Core Development Dependencies

#### Build and Development Tools
```json
{
  "dependencies": {
    "concurrently": "^8.2.2",
    "cross-env": "^7.0.3"
  },
  "devDependencies": {
    "eslint": "^8.55.0",
    "nodemon": "^3.0.2",
    "prettier": "^3.1.0"
  }
}
```

#### Concurrent Process Management
```javascript
// scripts/monitor.js
const { spawn } = require('child_process');
const { EventEmitter } = require('events');

class ProcessMonitor extends EventEmitter {
    constructor() {
        super();
        this.processes = new Map();
        this.startTime = Date.now();
    }

    startProcess(name, command, args = []) {
        const process = spawn(command, args, {
            stdio: ['pipe', 'pipe', 'pipe'],
            env: { ...process.env }
        });

        this.processes.set(name, process);

        process.stdout.on('data', (data) => {
            this.emit('stdout', name, data.toString());
        });

        process.stderr.on('data', (data) => {
            this.emit('stderr', name, data.toString());
        });

        process.on('close', (code) => {
            this.emit('close', name, code);
            this.processes.delete(name);
        });

        return process;
    }

    stopProcess(name) {
        const process = this.processes.get(name);
        if (process) {
            process.kill('SIGTERM');
            return true;
        }
        return false;
    }

    getAllProcesses() {
        return Array.from(this.processes.keys());
    }

    getProcessStatus(name) {
        const process = this.processes.get(name);
        return process ? {
            running: true,
            pid: process.pid,
            uptime: Date.now() - this.startTime
        } : { running: false };
    }
}

module.exports = ProcessMonitor;
```

#### Development Scripts
```javascript
// scripts/dev-setup.sh (executed via Node.js)
const { execSync } = require('child_process');
const fs = require('fs');
const path = require('path');

function setupDevelopmentEnvironment() {
    console.log('🚀 Setting up Claude Code Arena development environment...');

    // Create necessary directories
    const directories = [
        'logs',
        'uploads',
        'temp',
        'cache'
    ];

    directories.forEach(dir => {
        if (!fs.existsSync(dir)) {
            fs.mkdirSync(dir, { recursive: true });
            console.log(`✅ Created directory: ${dir}`);
        }
    });

    // Setup environment file
    if (!fs.existsSync('.env')) {
        fs.copyFileSync('.env.example', '.env');
        console.log('✅ Created .env file from .env.example');
    }

    // Install Python dependencies
    try {
        execSync('pip install -r requirements.txt', { stdio: 'inherit' });
        console.log('✅ Installed Python dependencies');
    } catch (error) {
        console.error('❌ Failed to install Python dependencies:', error.message);
    }

    // Run database migrations
    try {
        execSync('alembic upgrade head', { stdio: 'inherit' });
        console.log('✅ Ran database migrations');
    } catch (error) {
        console.error('❌ Failed to run migrations:', error.message);
    }

    console.log('🎉 Development environment setup complete!');
}

if (require.main === module) {
    setupDevelopmentEnvironment();
}

module.exports = { setupDevelopmentEnvironment };
```

---

## 🌐 External Service Dependencies

### Judge0 Code Execution Service

#### Configuration
```python
# Judge0 client configuration
JUDGE0_CONFIG = {
    "api_url": os.getenv("JUDGE0_API_URL", "http://localhost:2358"),
    "api_key": os.getenv("JUDGE0_API_KEY"),
    "timeout": 300,  # 5 minutes
    "max_memory": "128MB",
    "max_time": 5,
    "language_mapping": {
        "python": 71,
        "javascript": 93,
        "java": 91,
        "cpp": 54,
        "go": 78,
        "rust": 73,
        "php": 68,
        "ruby": 72
    }
}
```

#### Usage Integration
```python
import httpx
from typing import Dict, List, Optional

class Judge0Service:
    def __init__(self, config: Dict):
        self.config = config
        self.client = httpx.AsyncClient(
            base_url=config["api_url"],
            headers={"X-RapidAPI-Key": config["api_key"]} if config.get("api_key") else {}
        )

    async def submit_batch(self, submissions: List[Dict]) -> List[Dict]:
        """Submit multiple submissions for batch processing."""
        results = []

        for submission in submissions:
            try:
                # Prepare submission payload
                payload = {
                    "source_code": submission["code"],
                    "language_id": self.config["language_mapping"][submission["language"]],
                    "stdin": submission.get("stdin", ""),
                    "expected_output": submission.get("expected_output", ""),
                    "max_time": self.config["max_time"],
                    "max_memory": self.config["max_memory"],
                    "enable_network": False,
                    "enable_per_process_and_thread_time_limit": True,
                    "enable_per_process_and_thread_memory_limit": True,
                    "max_process_and_thread_time": 5,
                    "max_process_and_thread_memory": 128000000
                }

                # Submit to Judge0
                response = await self.client.post("/submissions", json=payload)
                response.raise_for_status()
                result = response.json()

                results.append({
                    "submission_id": submission["id"],
                    "judge0_token": result["token"],
                    "status": "submitted"
                })

            except Exception as e:
                results.append({
                    "submission_id": submission["id"],
                    "error": str(e),
                    "status": "failed"
                })

        return results

    async def get_results_batch(self, tokens: List[str]) -> List[Dict]:
        """Get results for multiple submissions."""
        results = []

        for token in tokens:
            try:
                response = await self.client.get(f"/submissions/{token}")
                response.raise_for_status()
                result = response.json()
                results.append({
                    "token": token,
                    "result": result
                })
            except Exception as e:
                results.append({
                    "token": token,
                    "error": str(e)
                })

        return results
```

### SonarQube Code Quality Service

#### Configuration
```python
SONARQUBE_CONFIG = {
    "url": os.getenv("SONARQUBE_URL", "http://localhost:9000"),
    "token": os.getenv("SONARQUBE_TOKEN"),
    "project_key_prefix": "claude-code-arena-",
    "default_quality_gate": "claude-code-arena-quality-gate",
    "language_mapping": {
        "python": "py",
        "javascript": "js",
        "typescript": "ts"
    }
}
```

#### Usage Integration
```python
import aiofiles
from pathlib import Path

class SonarQubeService:
    def __init__(self, config: Dict):
        self.config = config
        self.client = httpx.AsyncClient(
            base_url=config["url"],
            headers={"Authorization": f"Bearer {config['token']}"}
        )

    async def create_project_for_submission(self, submission_id: str, language: str) -> str:
        """Create a new SonarQube project for a submission."""
        project_key = f"{self.config['project_key_prefix']}{submission_id}"

        try:
            # Create project
            response = await self.client.post("/api/projects/create", params={
                "name": f"Submission {submission_id}",
                "project": project_key
            })
            response.raise_for_status()

            # Configure project settings
            await self.client.post("/api/project_settings/set", params={
                "project": project_key,
                "key": "language",
                "value": self.config["language_mapping"].get(language, "py")
            })

            return project_key

        except Exception as e:
            raise Exception(f"Failed to create SonarQube project: {e}")

    async def analyze_code(self, project_key: str, code: str, language: str) -> Dict:
        """Analyze code using SonarQube."""
        try:
            # Create temporary files for analysis
            temp_dir = Path(f"/tmp/sonarqube-{project_key}")
            temp_dir.mkdir(exist_ok=True)

            # Write code file
            file_extension = self.get_file_extension(language)
            code_file = temp_dir / f"main{file_extension}"

            async with aiofiles.open(code_file, 'w') as f:
                await f.write(code)

            # Upload file to SonarQube
            with open(code_file, 'rb') as f:
                await self.client.post(
                    f"/api/project_analyses/upload_file",
                    files={"file": (f"main{file_extension}", f, "text/plain")},
                    params={"project": project_key}
                )

            # Trigger analysis
            analysis_response = await self.client.post(
                "/api/analyses/create",
                params={"project": project_key}
            )

            # Get analysis results
            task_response = await self.client.get(
                f"/api/ce/task?component={project_key}"
            )

            task_data = task_response.json()
            if task_data["task"]["status"] == "SUCCESS":
                analysis_id = task_data["task"]["analysisId"]

                # Get quality metrics
                metrics_response = await self.client.get(
                    "/api/measures/component",
                    params={
                        "component": project_key,
                        "metricKeys": "coverage,complexity,duplicated_lines_density," +
                                   "maintainability_rating,security_hotspots"
                    }
                )

                metrics = metrics_response.json()
                return self.parse_metrics(metrics)
            else:
                return {"error": "Analysis failed", "status": task_data["task"]["status"]}

        except Exception as e:
            return {"error": str(e)}
        finally:
            # Cleanup
            if 'temp_dir' in locals():
                import shutil
                shutil.rmtree(temp_dir, ignore_errors=True)

    def get_file_extension(self, language: str) -> str:
        """Get file extension for language."""
        extensions = {
            "python": ".py",
            "javascript": ".js",
            "typescript": ".ts",
            "java": ".java",
            "cpp": ".cpp",
            "go": ".go",
            "rust": ".rs",
            "php": ".php",
            "ruby": ".rb"
        }
        return extensions.get(language, ".txt")

    def parse_metrics(self, metrics_data: Dict) -> Dict:
        """Parse SonarQube metrics response."""
        metrics = {}

        for measure in metrics_data.get("component", {}).get("measures", []):
            metric_key = measure["metric"]
            metric_value = measure.get("value")

            if metric_value:
                # Convert numeric values
                try:
                    if metric_key in ["coverage", "duplicated_lines_density"]:
                        metrics[metric_key] = float(metric_value)
                    elif metric_key == "complexity":
                        metrics[metric_key] = int(metric_value)
                    else:
                        metrics[metric_key] = metric_value
                except ValueError:
                    metrics[metric_key] = metric_value

        return metrics
```

### GitHub API Integration

#### Configuration
```python
GITHUB_CONFIG = {
    "api_url": "https://api.github.com",
    "client_id": os.getenv("GITHUB_CLIENT_ID"),
    "client_secret": os.getenv("GITHUB_CLIENT_SECRET"),
    "webhook_secret": os.getenv("GITHUB_WEBHOOK_SECRET"),
    "rate_limit": {
        "requests_per_hour": 5000,
        "burst_requests": 100
    }
}
```

#### Usage Integration
```python
import hmac
import hashlib
from typing import Dict, Optional

class GitHubService:
    def __init__(self, config: Dict):
        self.config = config
        self.client = httpx.AsyncClient(
            base_url=config["api_url"],
            headers={
                "Accept": "application/vnd.github.v3+json",
                "User-Agent": "Claude-Code-Arena/1.0.0"
            }
        )

    def verify_webhook_signature(self, payload: bytes, signature: str) -> bool:
        """Verify GitHub webhook signature."""
        if not self.config.get("webhook_secret"):
            return True

        expected_signature = hmac.new(
            self.config["webhook_secret"].encode(),
            payload,
            hashlib.sha256
        ).hexdigest()

        return hmac.compare_digest(
            f"sha256={expected_signature}",
            signature
        )

    async def get_user_info(self, access_token: str) -> Dict:
        """Get authenticated user information."""
        try:
            response = await self.client.get(
                "/user",
                headers={"Authorization": f"token {access_token}"}
            )
            response.raise_for_status()
            return response.json()
        except Exception as e:
            raise Exception(f"Failed to get user info: {e}")

    async def trigger_repository_workflow(self,
                                         owner: str,
                                         repo: str,
                                         workflow_id: str,
                                         inputs: Dict) -> Dict:
        """Trigger a GitHub Actions workflow."""
        try:
            response = await self.client.post(
                f"/repos/{owner}/{repo}/actions/workflows/{workflow_id}/dispatches",
                headers={"Authorization": f"token {self.config['access_token']}"},
                json={
                    "ref": "main",
                    "inputs": inputs
                }
            )
            response.raise_for_status()
            return {"status": "triggered", "message": "Workflow triggered successfully"}
        except Exception as e:
            return {"status": "failed", "error": str(e)}

    async def create_gist(self, content: str, filename: str, description: str = "") -> Dict:
        """Create a GitHub gist."""
        try:
            response = await self.client.post(
                "/gists",
                headers={"Authorization": f"token {self.config['access_token']}"},
                json={
                    "description": description,
                    "public": False,
                    "files": {
                        filename: {
                            "content": content
                        }
                    }
                }
            )
            response.raise_for_status()
            return response.json()
        except Exception as e:
            raise Exception(f"Failed to create gist: {e}")
```

---

## 🐳 Container and Infrastructure Dependencies

### Docker Configuration

#### Multi-stage Dockerfile
```dockerfile
# Development stage
FROM python:3.12-slim as development
WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y \
    gcc \
    postgresql-client \
    && rm -rf /var/lib/apt/lists/*

# Install Python dependencies
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy source code
COPY . .

# Install development dependencies
RUN pip install --no-cache-dir pytest pytest-cov black flake8 mypy

# Expose port
EXPOSE 8000

# Development command
CMD ["uvicorn", "src.main:app", "--host", "0.0.0.0", "--port", "8000", "--reload"]

# Production stage
FROM python:3.12-slim as production

# Create non-root user
RUN groupadd -r arena && useradd -r -g arena arena

WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y \
    gcc \
    postgresql-client \
    && rm -rf /var/lib/apt/lists/* \
    && apt-get clean

# Install Python dependencies
COPY requirements.txt .
RUN pip install --no-cache-dir --user -r requirements.txt

# Copy source code
COPY --chown=arena:arena . .

# Install application
RUN pip install --user -e .

# Switch to non-root user
USER arena

# Health check
HEALTHCHECK --interval=30s --timeout=30s --start-period=5s --retries=3 \
    CMD curl -f http://localhost:8000/health || exit 1

# Expose port
EXPOSE 8000

# Production command
CMD ["uvicorn", "src.main:app", "--host", "0.0.0.0", "--port", "8000", "--workers", "4"]
```

#### Docker Compose Development
```yaml
version: '3.8'

services:
  # Application service
  app:
    build:
      context: .
      target: development
    ports:
      - "8000:8000"
    environment:
      - DATABASE_URL=postgresql://postgres:password@db:5432/claude_code_arena_dev
      - REDIS_URL=redis://redis:6379/0
      - DEBUG=true
    volumes:
      - .:/app
      - node_modules:/app/node_modules
    depends_on:
      - db
      - redis
    networks:
      - arena-network

  # Database service
  db:
    image: postgres:15-alpine
    environment:
      - POSTGRES_DB=claude_code_arena_dev
      - POSTGRES_USER=postgres
      - POSTGRES_PASSWORD=password
    ports:
      - "5432:5432"
    volumes:
      - postgres_data:/var/lib/postgresql/data
      - ./scripts/init-db.sql:/docker-entrypoint-initdb.d/init.sql
    networks:
      - arena-network

  # Redis service
  redis:
    image: redis:7-alpine
    ports:
      - "6379:6379"
    volumes:
      - redis_data:/data
    networks:
      - arena-network

  # Monitoring services
  prometheus:
    image: prom/prometheus:latest
    ports:
      - "9090:9090"
    volumes:
      - ./monitoring/prometheus.yml:/etc/prometheus/prometheus.yml
      - prometheus_data:/prometheus
    networks:
      - arena-network

  grafana:
    image: grafana/grafana:latest
    ports:
      - "3000:3000"
    environment:
      - GF_SECURITY_ADMIN_PASSWORD=admin
    volumes:
      - grafana_data:/var/lib/grafana
      - ./grafana/dashboards:/etc/grafana/provisioning/dashboards
    networks:
      - arena-network

volumes:
  postgres_data:
  redis_data:
  prometheus_data:
  grafana_data:
  node_modules:

networks:
  arena-network:
    driver: bridge
```

---

## 🔄 Dependency Management

### Version Management Strategy

#### Semantic Versioning
```python
# Version constraints in requirements.txt
fastapi>=0.104.1,<0.105.0  # Allow patch updates, prevent breaking changes
psycopg2-binary>=2.9.9,<3.0.0  # Major version locked, patch updates allowed

# Development dependencies
pytest>=7.4.3,<8.0.0  # Major version locked
black>=23.11.0,<24.0.0  # Year-based versioning
```

#### Dependency Updates Workflow
```bash
#!/bin/bash
# scripts/update-dependencies.sh

set -e

echo "🔄 Updating dependencies..."

# Update Python dependencies
echo "Updating Python dependencies..."
pip list --outdated
pip-compile requirements.in

# Update Node.js dependencies
echo "Updating Node.js dependencies..."
npm outdated
npm update

# Run tests to ensure compatibility
echo "Running tests to verify compatibility..."
npm run test

# Update lock files
echo "Updating lock files..."
pip-compile --upgrade requirements.in
npm audit fix

echo "✅ Dependency update complete!"
```

### Security Management

#### Vulnerability Scanning
```yaml
# .github/workflows/security.yml
name: Security Scan
on: [push, pull_request]

jobs:
  security:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Run Safety
        run: |
          safety check --json --output safety-report.json || true

      - name: Run Bandit
        run: |
          bandit -r . -f json -o bandit-report.json || true

      - name: Run npm audit
        run: |
          npm audit --audit-level=high --json > npm-audit-report.json || true

      - name: Upload security reports
        uses: actions/upload-artifact@v4
        with:
          name: security-reports
          path: |
            safety-report.json
            bandit-report.json
            npm-audit-report.json
```

#### Security Policy
```python
# Security dependency requirements
# Only use libraries with active security maintenance
cryptography>=41.0.0,<42.0.0
pyjwt>=2.8.0,<3.0.0
passlib[bcrypt]>=1.7.4,<2.0.0

# Avoid libraries with known vulnerabilities
# Example: requests<2.25.0 has SSL verification issues
requests>=2.31.0,<3.0.0

# Security scanning tools
bandit>=1.7.5,<2.0.0
safety>=2.3.5,<3.0.0
```

### Performance Optimization

#### Dependency Selection Criteria

#### For Core Dependencies
- **Active Maintenance:** Regular updates and security patches
- **Performance:** Minimal overhead and good benchmarks
- **Compatibility:** Works well with other dependencies
- **Community Support:** Good documentation and community

#### For Development Dependencies
- **Speed:** Fast startup and execution
- **Integration:** Works well with CI/CD pipeline
- **Ease of Use:** Simple configuration and usage

#### Example: Database Driver Selection
```python
# psycopg2-binary - Chosen for:
# 1. Native PostgreSQL support
# 2. Async compatibility
# 3. Performance optimization
# 4. Active maintenance
psycopg2-binary>=2.9.9,<3.0.0

# Alternatives considered and rejected:
# - asyncpg: Great performance but limited feature set
# - pg8000: Pure Python but slower performance
# - sqlalchemy-asyncpg: Additional complexity without benefits
```

---

## 📊 Dependency Monitoring

### Health Checks

#### Service Health Monitoring
```python
class DependencyHealthChecker:
    def __init__(self):
        self.dependencies = {
            "database": self.check_database,
            "redis": self.check_redis,
            "judge0": self.check_judge0,
            "sonarqube": self.check_sonarqube,
            "github": self.check_github
        }

    async def check_all_dependencies(self) -> Dict[str, Any]:
        """Check health of all dependencies."""
        results = {}

        for name, checker in self.dependencies.items():
            try:
                result = await checker()
                results[name] = {
                    "status": "healthy" if result else "unhealthy",
                    "details": result,
                    "checked_at": datetime.utcnow().isoformat()
                }
            except Exception as e:
                results[name] = {
                    "status": "error",
                    "error": str(e),
                    "checked_at": datetime.utcnow().isoformat()
                }

        return results

    async def check_database(self) -> Dict:
        """Check database connectivity."""
        try:
            engine = create_engine(settings.database_url)
            with engine.connect() as conn:
                result = conn.execute(text("SELECT 1"))
                return {"connection": "ok", "response": str(result.scalar())}
        except Exception as e:
            raise Exception(f"Database connection failed: {e}")

    async def check_redis(self) -> Dict:
        """Check Redis connectivity."""
        try:
            redis_client = redis.from_url(settings.redis_url)
            redis_client.ping()
            return {"connection": "ok"}
        except Exception as e:
            raise Exception(f"Redis connection failed: {e}")

    async def check_judge0(self) -> Dict:
        """Check Judge0 service availability."""
        try:
            async with httpx.AsyncClient() as client:
                response = await client.get(f"{settings.judge0_url}/about")
                response.raise_for_status()
                return {"status": "available", "version": response.json().get("version")}
        except Exception as e:
            raise Exception(f"Judge0 unavailable: {e}")
```

### Performance Metrics

#### Dependency Performance Monitoring
```python
# Prometheus metrics for dependency performance
DEPENDENCY_REQUEST_DURATION = Histogram(
    'dependency_request_duration_seconds',
    'Duration of dependency requests',
    ['dependency', 'operation']
)

DEPENDENCY_REQUEST_COUNT = Counter(
    'dependency_request_count_total',
    'Total dependency requests',
    ['dependency', 'operation', 'status']
)

# Usage example
async def monitored_judge0_request(operation: str, **kwargs):
    """Monitor Judge0 API requests."""
    start_time = time.time()

    try:
        result = await judge0_client.request(operation, **kwargs)
        DEPENDENCY_REQUEST_COUNT.labels(
            dependency='judge0',
            operation=operation,
            status='success'
        ).inc()
        return result
    except Exception as e:
        DEPENDENCY_REQUEST_COUNT.labels(
            dependency='judge0',
            operation=operation,
            status='error'
        ).inc()
        raise
    finally:
        DEPENDENCY_REQUEST_DURATION.labels(
            dependency='judge0',
            operation=operation
        ).observe(time.time() - start_time)
```

---

## 📋 Dependency Compliance Checklist

### ✅ Current Status
- [x] All dependencies have version constraints
- [x] Security scanning implemented
- [x] Dependency update automation
- [x] Performance monitoring in place
- [x] Health checks for external services
- [x] Documentation for all major dependencies

### 🔄 Ongoing Maintenance
- [x] Monthly dependency review
- [x] Quarterly security audit
- [x] Performance benchmarking
- [x] License compliance checking

### 📋 Future Enhancements
- [ ] Dependency vulnerability automation
- [ ] Performance regression testing
- [ ] Cost optimization for cloud services
- [ ] Multi-region service redundancy
- [ ] Advanced dependency graph analysis
- [ ] Automated dependency pruning
- [ ] License management automation

---

## 🎯 Dependency Usage Guidelines

### For Developers

1. **Always specify version ranges** in requirements.txt
2. **Check security implications** before adding new dependencies
3. **Run vulnerability scans** regularly
4. **Update dependencies** through established procedures
5. **Document new dependencies** in this documentation

### For Operations Team

1. **Monitor dependency health** continuously
2. **Track performance metrics** for external services
3. **Maintain backup services** for critical dependencies
4. **Plan for service outages** and dependencies
5. **Regular security audits** of all dependencies

### For Security Team

1. **Review new dependencies** before approval
2. **Monitor vulnerability disclosures** for all dependencies
3. **Maintain security policies** for dependency usage
4. **Conduct regular security audits**
5. **Plan incident response** for dependency breaches