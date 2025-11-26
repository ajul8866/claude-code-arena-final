# AGENTS.md - Claude Code Arena AI Assistant Guide

**Purpose:** Comprehensive guide for AI assistants working with the Claude Code Arena codebase. This document contains project-specific information not typically found in standard README files.

**Last Updated:** November 25, 2025
**Project Version:** 1.0.0
**Development Status:** Production Ready (Step 3 Complete)

---

## 🎯 Quick Start for AI Assistants

### Essential Knowledge
- **Primary Language:** Python (FastAPI backend)
- **Secondary Language:** Node.js (development tools)
- **Architecture:** Microservices with Docker containerization
- **Testing:** TDD methodology with 90%+ coverage requirement
- **Current Status:** Step 3 completed - CI/CD and Docker infrastructure ready

### Immediate Commands
```bash
# Start development environment
npm run dev

# Run tests (current: 151/179 passing - 84% success rate)
npm run test

# Build application
npm run build

# Check code quality
npm run lint
```

### Key Project Structure
```
Claude Code Arena/
├── src/                    # Main Python/FastAPI application
│   ├── main.py            # Application entry point
│   └── config/            # Configuration modules
├── tests/                 # Comprehensive test suite
├── .github/workflows/     # Production CI/CD pipeline
├── .sop/summary/         # Detailed documentation (THIS IS PRIMARY)
└── scripts/               # Development and build scripts
```

---

## 🧠 How AI Assistants Should Use This Project

### 🎯 Primary Strategy

**Always start with `.sop/summary/index.md`** - it contains comprehensive metadata and guidance for AI assistants.

### 📚 Recommended Reading Order for Different Tasks

#### For **Code Understanding** Tasks:
1. `codebase_info.md` - Project overview and current status
2. `architecture.md` - System design and patterns
3. `components.md` - Find specific functionality locations
4. `data_models.md` - Understand data structures

#### For **Development** Tasks:
1. `workflows.md` - Development procedures and TDD methodology
2. `dependencies.md` - Library usage and constraints
3. `components.md` - Component responsibilities and interfaces
4. `architecture.md` - Design patterns to follow

#### For **Debugging** Tasks:
1. `workflows.md` - Troubleshooting procedures
2. `components.md` - Component-specific debugging
3. `dependencies.md` - External service issues
4. `interfaces.md` - API contract validation

#### For **Enhancement** Tasks:
1. `architecture.md` - Design patterns and decisions
2. `components.md` - Extension points and interfaces
3. `data_models.md` - Data structure evolution
4. `workflows.md` - Development procedures

### 🔍 Finding Information Quickly

**Looking for specific functionality?**
- Check `components.md` for component locations
- Search `interfaces.md` for API endpoints
- Review `workflows.md` for procedures

**Need to understand system design?**
- Start with `architecture.md` for patterns
- Review `data_models.md` for relationships
- Check `components.md` for responsibilities

**Working with external services?**
- `dependencies.md` has integration details
- `interfaces.md` has API contracts
- `workflows.md` has operational procedures

---

## 🛠️ Development Patterns You Must Follow

### Test-Driven Development (TDD) - MANDATORY

**Every feature MUST follow TDD cycle:**

1. **RED Phase:** Write failing tests first
   ```python
   # Write this test FIRST - it will fail initially
   def test_create_competition_success(self):
       competition_data = {"name": "Test Competition"}
       result = competition_service.create_competition(competition_data)
       assert result.status == "created"
   ```

2. **GREEN Phase:** Make minimal code to pass tests
   ```python
   # Minimal implementation just to pass the test
   def create_competition(self, data: dict) -> Competition:
       return Competition(name=data["name"], status="created")
   ```

3. **REFACTOR Phase:** Improve code quality while maintaining functionality
   ```python
   # Enhanced implementation with validation and error handling
   def create_competition(self, data: dict) -> Competition:
       self.validate_competition_data(data)
       competition = self.build_competition(data)
       return self.save_competition(competition)
   ```

### Code Quality Standards

**Always run quality checks before committing:**
```bash
npm run lint      # Black + Flake8 + ESLint
npm run typecheck  # MyPy static analysis
npm run security   # Bandit + Safety scanning
npm run test       # Full test suite with coverage
```

### Commit Message Format (STRICT)
```bash
# Format: type(scope): description
feat(competitions): add competition creation endpoint
fix(database): resolve connection pooling issue
refactor(auth): simplify JWT token validation
docs(api): update competition API documentation
test(submissions): add edge case tests for code validation
```

---

## 🏗️ Critical Architecture Understanding

### Current Implementation Status

**✅ Completed (Step 3):**
- FastAPI application with health endpoints
- PostgreSQL and Redis configuration
- Docker containerization with multi-stage builds
- GitHub Actions CI/CD pipeline with quality gates
- Comprehensive monitoring setup (Prometheus + Grafana)
- Security scanning and hardening
- 84% test pass rate (151/179 tests passing)

**🚧 In Development (Step 4+):**
- Competition management APIs
- Agent registration and authentication
- Code submission and evaluation system
- WebSocket real-time communication
- Advanced monitoring and alerting

### Key Design Patterns

1. **Factory Pattern:** `create_app()` function in `src/main.py`
2. **Dependency Injection:** Configuration modules in `src/config/`
3. **Middleware Pattern:** CORS, security, logging middleware
4. **Context Manager:** Application lifespan management

### Database Connection Pattern
```python
# Always use this pattern for database operations
from src.config.database import db_config

class SomeService:
    def __init__(self):
        self.db_config = db_config

    def get_connection_info(self):
        return self.db_config.get_connection_info()
```

### Logging Pattern
```python
# Use structured logging with context
from src.config.logging import get_logger

logger = get_logger(__name__)

def some_function():
    logger.info("Processing request", extra={"user_id": "123", "action": "create"})
```

---

## 🔧 Working with the Codebase

### Making Changes - Step-by-Step

1. **Create Feature Branch**
   ```bash
   git checkout -b feature/your-feature-name
   ```

2. **Follow TDD Process**
   ```bash
   # Write tests first
   vim tests/test_your_feature.py

   # Run tests (should fail)
   npm run test tests/test_your_feature.py

   # Implement minimal code
   vim src/services/your_feature.py

   # Run tests again (should pass)
   npm run test tests/test_your_feature.py
   ```

3. **Quality Checks**
   ```bash
   npm run lint
   npm run typecheck
   npm run security
   npm run test  # Full test suite
   ```

4. **Commit and Push**
   ```bash
   git add .
   git commit -m "feat(your-feature): implement awesome feature"
   git push origin feature/your-feature-name
   ```

### Adding New Dependencies

**Python dependencies:**
```bash
# Add to requirements.txt with version constraints
pip install new-library>=1.0.0,<2.0.0

# Update requirements.txt manually
echo "new-library>=1.0.0,<2.0.0" >> requirements.txt

# Test the dependency
npm run test
```

**Node.js dependencies:**
```bash
# Install with version specification
npm install new-library@^1.0.0 --save-dev

# Test the dependency
npm run lint
```

### Database Changes

**Never modify database directly - use migrations:**
```bash
# Create new migration
alembic revision --autogenerate -m "add new table"

# Apply migration
alembic upgrade head

# Test migration
npm run test  # Tests should use migrated schema
```

---

## 🚨 Common Pitfalls and Solutions

### ❌ Don't Do This

**Skipping TDD:**
```python
# WRONG: Writing code without tests
def process_submission(code):
    # Complex logic without tests
    return result
```

**Hardcoding Configuration:**
```python
# WRONG: Hardcoded values
database_url = "postgresql://user:pass@localhost/db"
```

**Ignoring Error Handling:**
```python
# WRONG: No error handling
def call_external_api():
    response = requests.get(url)
    return response.json()  # Could fail!
```

### ✅ Do This Instead

**Always Write Tests First:**
```python
# CORRECT: Test-driven development
def test_process_submission_success(self):
    code = "def hello(): return 'world'"
    result = process_submission(code)
    assert result["status"] == "success"

def test_process_submission_invalid_code(self):
    code = "invalid python syntax"
    with pytest.raises(SyntaxError):
        process_submission(code)
```

**Use Configuration Management:**
```python
# CORRECT: Use environment variables
from src.config.database import db_config

def get_database_connection():
    return db_config.get_database_url()
```

**Implement Proper Error Handling:**
```python
# CORRECT: Comprehensive error handling
async def call_external_api():
    try:
        response = await httpx.get(url, timeout=30)
        response.raise_for_status()
        return response.json()
    except httpx.TimeoutException:
        raise ExternalServiceTimeout("API request timed out")
    except httpx.HTTPStatusError as e:
        raise ExternalServiceError(f"API request failed: {e}")
```

---

## 📊 Current System Limitations

### Known Issues to Be Aware Of

1. **Test Coverage:** Currently 84% (151/179 tests passing)
   - Some edge cases not yet covered
   - Integration tests still being developed

2. **API Endpoints:** Many documented endpoints are planned but not implemented
   - Check implementation status before using
   - Refer to `interfaces.md` for current status

3. **External Services:** Some integrations are mock/simulated
   - Judge0 integration planned but not fully implemented
   - SonarQube integration configured but not active

4. **Performance:** Not yet production-optimized
   - Database queries need optimization
   - Caching strategies to be implemented in Step 4

### Working Within Limitations

**When implementing new features:**
1. Check if dependencies are available
2. Mock external services if needed
3. Add comprehensive tests for edge cases
4. Document limitations in code comments

**When troubleshooting:**
1. Check if issue relates to missing implementations
2. Review test failures for expected behavior
3. Consider whether feature is planned vs. implemented

---

## 🔍 Debugging Guide for AI Assistants

### Systematic Debugging Approach

#### Step 1: Check System Status
```bash
# Check if services are running
curl http://localhost:8000/health

# Check database connectivity
npm run test:infrastructure

# Check test status
npm run test -- --tb=short
```

#### Step 2: Identify Component
```bash
# Is it a database issue?
grep -r "database" src/ tests/

# Is it a configuration issue?
grep -r "DATABASE_URL\|REDIS_URL" .env*

# Is it a test issue?
pytest tests/test_specific_file.py -v
```

#### Step 3: Use Available Tools
```bash
# Detailed error output
npm run test -- --tb=long

# Type checking
npm run typecheck

# Security scanning
npm run security
```

#### Step 4: Check Logs
```bash
# Application logs
tail -f logs/claude-arena.log

# Test output
cat test_results.log | grep ERROR
```

### Common Error Patterns

**Database Connection Issues:**
```
Error: sqlalchemy.exc.OperationalError: could not connect to server
Solution: Check PostgreSQL is running and DATABASE_URL is correct
```

**Import Issues:**
```
ModuleNotFoundError: No module named 'src.config'
Solution: Check PYTHONPATH includes project root
```

**Test Failures:**
```
AssertionError: Expected 200 but got 404
Solution: Check if endpoint is implemented or test is correct
```

---

## 🎯 Specific Task Guidance

### Adding New API Endpoints

1. **Read `interfaces.md`** to understand planned API structure
2. **Check `components.md`** for responsible service
3. **Follow TDD process** with comprehensive test cases
4. **Update data models** in `data_models.md` if needed
5. **Add to API documentation** with examples

### Implementing New Business Logic

1. **Review `architecture.md`** for design patterns
2. **Check `components.md`** for existing similar functionality
3. **Create service class** following established patterns
4. **Add comprehensive unit tests** (90% coverage required)
5. **Update `workflows.md`** if new procedures are needed

### Database Schema Changes

1. **Always use Alembic migrations**
2. **Update `data_models.md`** with new schema
3. **Add tests for migration** (up and down)
4. **Consider data migration** if changing existing tables
5. **Test with both empty and populated databases**

### Performance Optimization

1. **Profile before optimizing** - use current metrics as baseline
2. **Focus on database queries** - most common bottleneck
3. **Implement caching** using Redis patterns
4. **Add performance tests** to prevent regressions
5. **Update `dependencies.md`** with any new libraries

---

## 📋 Quick Reference

### Essential Files to Know

| File | Purpose | AI Assistant Usage |
|------|---------|-------------------|
| `.sop/summary/index.md` | **PRIMARY** - Knowledge base | **ALWAYS start here** |
| `src/main.py` | Application entry point | Understanding app structure |
| `src/config/database.py` | Database configuration | DB connection patterns |
| `tests/` | Test suite | Test examples and patterns |
| `package.json` | Build scripts | Development commands |
| `requirements.txt` | Python dependencies | Library usage |
| `.github/workflows/ci-cd.yml` | CI/CD pipeline | Understanding automation |

### Critical Commands

```bash
# Development
npm run dev              # Start all services
npm run test             # Run all tests
npm run test:unit        # Unit tests only
npm run lint             # Code quality checks

# Database
alembic upgrade head     # Apply migrations
alembic revision --autogenerate -m "message"  # Create migration

# Docker
docker-compose up -d    # Start containers
docker-compose logs -f  # View logs
```

### Code Patterns to Remember

```python
# Configuration pattern
from src.config.database import db_config
db_url = db_config.get_database_url()

# Logging pattern
from src.config.logging import get_logger
logger = get_logger(__name__)

# FastAPI pattern
from fastapi import FastAPI, HTTPException
@app.get("/endpoint")
async def endpoint():
    return {"status": "ok"}
```

---

## ⚡ Pro Tips for AI Assistants

### When Adding New Features
1. **Always check existing components first** - don't duplicate functionality
2. **Follow TDD strictly** - tests before implementation
3. **Update documentation immediately** - don't let it get stale
4. **Consider test coverage** - aim for 100% on new code
5. **Think about performance** - database queries are critical

### When Debugging Issues
1. **Start with health checks** - verify basic functionality
2. **Check recent changes** - look at git log for recent commits
3. **Use specific test runs** - isolate problematic areas
4. **Review error messages carefully** - they often contain solutions
5. **Consider system constraints** - some features aren't implemented yet

### When Writing Code
1. **Follow existing patterns** - consistency is key
2. **Add meaningful comments** - explain business logic
3. **Handle errors gracefully** - provide useful error messages
4. **Use type hints** - improves maintainability
5. **Test edge cases** - think about what could go wrong

---

## 🎯 Mission Success Criteria

### For Code Changes
- ✅ All tests pass (aim for 100% on new code)
- ✅ Code quality checks pass (lint, typecheck, security)
- ✅ Documentation updated if needed
- ✅ Follows established patterns
- ✅ No regression in existing functionality

### For Bug Fixes
- ✅ Root cause identified and fixed
- ✅ Tests added to prevent regression
- ✅ Impact assessment completed
- ✅ Documentation updated if behavior changed
- ✅ Verified fix doesn't break other functionality

### For New Features
- ✅ Requirements clearly understood
- ✅ TDD process followed completely
- ✅ Comprehensive test coverage
- ✅ Performance considerations addressed
- ✅ Security implications reviewed
- ✅ Documentation complete and accurate

---

**Remember:** This guide is specifically designed for AI assistants. Always start with `.sop/summary/index.md` for the most comprehensive and up-to-date information about working with this codebase. The detailed documentation in `.sop/summary/` is your primary resource for understanding and contributing to the Claude Code Arena project.