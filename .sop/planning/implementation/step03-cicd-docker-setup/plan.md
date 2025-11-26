# Claude Code Arena - Step 3: CI/CD & Docker Setup - Implementation Plan

## Executive Summary

This document outlines the comprehensive Test-Driven Development (TDD) implementation plan for Step 3: CI/CD & Docker Setup. Following the Code Assist SOP methodology, this plan emphasizes creating failing tests first (RED phase), implementing minimal functionality to pass tests (GREEN phase), and optimizing for production (REFACTOR phase).

**Current State Analysis:**
- ✅ Development environment complete with Docker Compose, FastAPI, PostgreSQL, Redis
- ✅ Comprehensive tooling: linting, testing, security scanning, code quality
- ✅ Package.json with 30+ scripts ready for CI/CD integration
- ❌ No GitHub Actions workflows exist
- ❌ No production Docker configuration
- ❌ No quality gates or deployment automation

**Implementation Target:**
Transform development setup into production-ready CI/CD pipeline with comprehensive automation, quality gates, and deployment capabilities.

## 3.1 Test Strategy Design (RED Phase)

### 3.1.1 Philosophy-Driven Testing Approach

**TDD for Infrastructure:**
- **RED First**: Write failing tests that define desired CI/CD behavior
- **Test Coverage**: 100% for pipeline logic, 95%+ for Docker configurations
- **BDD Style**: Behavior-driven scenarios for pipeline functionality
- **Integration Focus**: End-to-end pipeline validation

**Quality Gates Testing:**
- **Failure Scenarios**: Test that gates properly fail when standards violated
- **Recovery Testing**: Validate remediation guidance and fix verification
- **Performance Testing**: Pipeline execution time and resource utilization
- **Security Testing**: Vulnerability detection and prevention

### 3.1.2 GitHub Actions Workflow Test Scenarios

#### Primary Workflow Tests
```python
# tests/cicd/test_github_actions_workflows.py
import pytest
import yaml
from pathlib import Path

class TestGitHubActionsWorkflowStructure:
    """Test GitHub Actions workflow file structure and validation."""

    def test_ci_workflow_file_exists(self):
        """Test that .github/workflows/ci.yml exists and is valid YAML."""
        workflow_path = Path(".github/workflows/ci.yml")
        assert workflow_path.exists(), "CI workflow file should exist"

        with open(workflow_path) as f:
            workflow = yaml.safe_load(f)
        assert workflow is not None, "Workflow should be valid YAML"
        assert "name" in workflow, "Workflow should have name"
        assert "on" in workflow, "Workflow should have triggers"
        assert "jobs" in workflow, "Workflow should have jobs"

    def test_ci_workflow_triggers_configuration(self):
        """Test that CI workflow triggers on appropriate events."""
        workflow = self._load_workflow("ci.yml")
        triggers = workflow["on"]

        assert "push" in triggers, "Should trigger on push"
        assert "branches" in triggers["push"], "Should specify branches"
        assert "main" in triggers["push"]["branches"], "Should trigger on main branch"
        assert "pull_request" in triggers, "Should trigger on pull requests"

    def test_ci_workflow_jobs_structure(self):
        """Test that CI workflow has required jobs in proper order."""
        workflow = self._load_workflow("ci.yml")
        jobs = workflow["jobs"]

        required_jobs = [
            "lint-and-format",
            "security-scan",
            "test-coverage",
            "build-packages",
            "quality-gates"
        ]

        for job in required_jobs:
            assert job in jobs, f"Should have {job} job"

        # Test job dependencies (execution order)
        assert "needs" in jobs["test-coverage"], "Tests should depend on linting"
        assert "lint-and-format" in jobs["test-coverage"]["needs"]
        assert "needs" in jobs["build-packages"], "Build should depend on tests"
        assert "test-coverage" in jobs["build-packages"]["needs"]

    def test_parallel_execution_optimization(self):
        """Test that compatible jobs run in parallel."""
        workflow = self._load_workflow("ci.yml")
        jobs = workflow["jobs"]

        # Linting jobs should run in parallel
        lint_job = jobs["lint-and-format"]
        assert "strategy" in lint_job, "Lint job should use matrix strategy"
        assert "matrix" in lint_job["strategy"], "Should define matrix for parallel execution"

        # Security scan should run in parallel with linting
        assert "needs" not in jobs["security-scan"], "Security scan should run immediately"

    def test_quality_gates_enforcement(self):
        """Test that quality gates can fail the pipeline."""
        workflow = self._load_workflow("ci.yml")
        quality_job = workflow["jobs"]["quality-gates"]

        assert "if" in quality_job, "Quality gates should have conditional execution"
        assert "steps" in quality_job, "Should have validation steps"

        # Check for SonarQube integration
        sonar_steps = [s for s in quality_job["steps"] if "sonar" in str(s).lower()]
        assert len(sonar_steps) > 0, "Should integrate SonarQube analysis"

class TestDeploymentWorkflow:
    """Test deployment workflow functionality."""

    def test_deployment_workflow_exists(self):
        """Test that deployment workflow exists with proper structure."""
        workflow_path = Path(".github/workflows/deploy.yml")
        assert workflow_path.exists(), "Deployment workflow should exist"

        workflow = self._load_workflow("deploy.yml")
        assert "on" in workflow, "Should have triggers"
        assert "workflow_run" in workflow["on"], "Should trigger on CI completion"

    def test_environment_specific_deployment(self):
        """Test that deployment supports staging and production environments."""
        workflow = self._load_workflow("deploy.yml")
        jobs = workflow["jobs"]

        assert "deploy-staging" in jobs, "Should have staging deployment job"
        assert "deploy-production" in jobs, "Should have production deployment job"

        # Production deployment should require approval
        prod_job = jobs["deploy-production"]
        assert "environment" in prod_job, "Production should have environment protection"
        assert prod_job["environment"] == "production", "Should use production environment"

    def test_rollback_mechanism(self):
        """Test that deployment includes rollback capability."""
        workflow = self._load_workflow("deploy.yml")
        jobs = workflow["jobs"]

        # Check for rollback job
        assert "rollback" in jobs, "Should have rollback job"
        rollback_job = jobs["rollback"]

        assert "if" in rollback_job, "Rollback should be conditional"
        assert "failure()" in rollback_job["if"], "Should trigger on failure"

class TestWorkflowPerformanceOptimization:
    """Test workflow performance and resource optimization."""

    def test_caching_configuration(self):
        """Test that workflows use caching effectively."""
        workflow = self._load_workflow("ci.yml")

        # Check for action cache
        cache_steps = []
        for job in workflow["jobs"].values():
            if "steps" in job:
                cache_steps.extend([s for s in job["steps"] if "actions/cache" in str(s)])

        assert len(cache_steps) > 0, "Should use action caching"

        # Verify cache keys
        for step in cache_steps:
            assert "key" in step["with"], "Cache should have proper key"
            assert "restore-keys" in step["with"], "Should have fallback keys"

    def test_parallel_test_execution(self):
        """Test that tests run in parallel with proper sharding."""
        workflow = self._load_workflow("ci.yml")
        test_job = workflow["jobs"]["test-coverage"]

        if "strategy" in test_job and "matrix" in test_job["strategy"]:
            matrix = test_job["strategy"]["matrix"]
            assert "shard-index" in matrix, "Should shard tests for parallel execution"
            assert "shard-total" in matrix, "Should define total number of shards"

    def test_resource_limits_configuration(self):
        """Test that jobs have appropriate resource limits."""
        workflow = self._load_workflow("ci.yml")

        for job_name, job in workflow["jobs"].items():
            # Resource-intensive jobs should have larger runners
            if "build" in job_name.lower() or "test" in job_name.lower():
                if "runs-on" in job:
                    runner = job["runs-on"]
                    assert "ubuntu-latest" in runner or "ubuntu-20.04" in runner, "Should use appropriate runners"
```

#### Production Docker Configuration Tests
```python
# tests/cicd/test_production_docker.py
import pytest
import docker
from pathlib import Path

class TestProductionDockerfile:
    """Test production Dockerfile configuration and optimization."""

    def test_production_dockerfile_exists(self):
        """Test that Dockerfile.prod exists and is valid."""
        dockerfile_path = Path("Dockerfile.prod")
        assert dockerfile_path.exists(), "Production Dockerfile should exist"

        with open(dockerfile_path) as f:
            content = f.read()

        # Check for multi-stage build
        assert "FROM" in content, "Should have FROM instructions"
        assert content.count("FROM") >= 2, "Should use multi-stage build"

        # Check for production optimizations
        assert "as production" in content.lower(), "Should have production stage"
        assert "slim" in content.lower() or "alpine" in content.lower(), "Should use minimal base images"

    def test_production_dockerfile_security(self):
        """Test production Dockerfile security configurations."""
        with open("Dockerfile.prod") as f:
            content = f.read()

        # Non-root user
        assert "USER" in content, "Should run as non-root user"
        assert "RUN adduser" in content or "USER app" in content, "Should create and use app user"

        # Minimal attack surface
        assert "apt-get clean" in content or "rm -rf /var/lib/apt/lists" in content, "Should clean package caches"

        # No development tools
        dev_tools = ["gcc", "g++", "make", "curl", "wget"]
        for tool in dev_tools:
            if tool in content:
                lines_with_tool = [line for line in content.split('\n') if tool in line]
                # Development tools should only be in build stages, not final image
                assert all("as production" not in line or line.strip().startswith("#") for line in lines_with_tool), \
                    f"Development tool {tool} should not be in production stage"

    def test_production_dockerfile_optimization(self):
        """Test production Dockerfile optimization techniques."""
        with open("Dockerfile.prod") as f:
            content = f.read()

        # Layer optimization
        copy_lines = [line for line in content.split('\n') if line.strip().startswith('COPY')]
        requirements_copy = [line for line in copy_lines if 'requirements' in line]
        app_copy = [line for line in copy_lines if '.' in line and 'requirements' not in line]

        assert len(requirements_copy) > 0, "Should copy requirements separately"
        assert len(app_copy) > 0, "Should copy application code"

        # Verify order (requirements before app code for better caching)
        req_line_num = content.index('\n'.join(requirements_copy)) if requirements_copy else -1
        app_line_num = content.index('\n'.join(app_copy)) if app_copy else -1
        assert req_line_num < app_line_num, "Should copy requirements before app code"

    def test_docker_build_success(self):
        """Test that production Docker image builds successfully."""
        client = docker.from_env()

        try:
            # Build image
            image, build_logs = client.images.build(
                path=".",
                dockerfile="Dockerfile.prod",
                tag="claude-code-arena:test",
                rm=True
            )

            assert image is not None, "Image should build successfully"

            # Test image size
            image_info = image.attrs
            size_mb = image_info['Size'] / (1024 * 1024)
            assert size_mb < 500, f"Production image should be < 500MB, got {size_mb:.1f}MB"

        finally:
            # Cleanup
            try:
                client.images.remove("claude-code-arena:test")
            except:
                pass

    def test_production_image_runtime(self):
        """Test that production image runs correctly."""
        client = docker.from_env()

        try:
            # Build and run container
            image, _ = client.images.build(
                path=".",
                dockerfile="Dockerfile.prod",
                tag="claude-code-arena:test",
                rm=True
            )

            container = client.containers.run(
                "claude-code-arena:test",
                ports={'8000/tcp': None},
                environment={
                    'ENVIRONMENT': 'test',
                    'DATABASE_URL': 'sqlite:///test.db'
                },
                detach=True,
                remove=False
            )

            # Wait for startup
            import time
            time.sleep(10)

            # Check health
            container.reload()
            assert container.status == 'running', "Container should be running"

            # Test health check endpoint
            exit_code, output = container.exec_run("curl -f http://localhost:8000/health")
            assert exit_code == 0, "Health check should pass"

        finally:
            # Cleanup
            try:
                container.stop()
                container.remove()
                client.images.remove("claude-code-arena:test")
            except:
                pass

class TestProductionDockerCompose:
    """Test production Docker Compose configuration."""

    def test_production_compose_exists(self):
        """Test that docker-compose.prod.yml exists."""
        compose_path = Path("docker-compose.prod.yml")
        assert compose_path.exists(), "Production compose file should exist"

        with open(compose_path) as f:
            compose = yaml.safe_load(f)

        assert "services" in compose, "Should have services definition"
        assert "version" in compose, "Should specify compose version"

    def test_production_service_configuration(self):
        """Test production service configurations."""
        with open("docker-compose.prod.yml") as f:
            compose = yaml.safe_load(f)

        services = compose["services"]

        # API service should use production image
        assert "api" in services, "Should have API service"
        api_service = services["api"]
        assert "build" not in api_service or "dockerfile" in api_service.get("build", {}), \
            "Should use production Dockerfile"

        # Production optimizations
        if "restart" in api_service:
            assert api_service["restart"] in ["unless-stopped", "always"], "Should auto-restart"

        # Security configurations
        if "user" in api_service:
            assert api_service["user"] != "root", "Should not run as root"

    def test_database_production_config(self):
        """Test production database configuration."""
        with open("docker-compose.prod.yml") as f:
            compose = yaml.safe_load(f)

        if "postgres" in compose["services"]:
            postgres = compose["services"]["postgres"]

            # Production security
            assert "environment" in postgres, "Should have environment variables"
            env_vars = postgres["environment"]
            assert "POSTGRES_PASSWORD" in env_vars, "Should have password"
            assert env_vars["POSTGRES_PASSWORD"] != "postgres", "Should not use default password"

            # Persistence
            assert "volumes" in postgres, "Should have persistent volumes"
```

### 3.1.3 Quality Gates Test Scenarios

```python
# tests/cicd/test_quality_gates.py
import pytest
import subprocess
import json

class TestQualityGateEnforcement:
    """Test that quality gates properly enforce standards."""

    def test_test_coverage_thresholds(self):
        """Test that coverage thresholds are enforced."""
        # Run tests with coverage
        result = subprocess.run(
            ["npm", "run", "test:coverage"],
            capture_output=True,
            text=True,
            cwd="/root/ajul"
        )

        assert result.returncode == 0, "Tests should pass"

        # Parse coverage output
        coverage_lines = [line for line in result.stdout.split('\n') if '%' in line]
        total_line = [line for line in coverage_lines if 'TOTAL' in line][0] if coverage_lines else None

        if total_line:
            # Extract coverage percentage
            coverage_pct = int(total_line.split()[-2].replace('%', ''))
            assert coverage_pct >= 90, f"Coverage should be >= 90%, got {coverage_pct}%"

    def test_lint_quality_gates(self):
        """Test that linting quality gates fail appropriately."""
        # Test with intentionally bad code
        bad_code_file = "test_bad_code.py"
        with open(bad_code_file, "w") as f:
            f.write("""
# Bad code for testing quality gates
def badly_formatted_function(    too_many_spaces   ):
    unused_variable = 'this is unused'
    return 'bad formatting'
""")

        try:
            # Lint should fail
            result = subprocess.run(
                ["npm", "run", "lint:python"],
                capture_output=True,
                text=True,
                cwd="/root/ajul"
            )

            assert result.returncode != 0, "Lint should fail on bad code"
            assert "E201" in result.stderr or "E202" in result.stderr, "Should detect formatting issues"

        finally:
            # Cleanup
            Path(bad_code_file).unlink(missing_ok=True)

    def test_security_scan_gates(self):
        """Test that security scanning gates catch vulnerabilities."""
        # Create file with security issue
        vulnerable_file = "test_vulnerable.py"
        with open(vulnerable_file, "w") as f:
            f.write("""
import subprocess
import os

def dangerous_function(user_input):
    # This is a security vulnerability - command injection
    os.system(f"echo {user_input}")
    return True
""")

        try:
            # Security scan should detect issues
            result = subprocess.run(
                ["bandit", "-r", ".", "-f", "json"],
                capture_output=True,
                text=True,
                cwd="/root/ajul"
            )

            # Parse JSON output for security issues
            if result.stdout:
                bandit_output = json.loads(result.stdout)
                assert len(bandit_output.get("results", [])) > 0, "Should detect security issues"

                # Check for high severity issues
                high_issues = [r for r in bandit_output["results"] if r["issue_severity"] == "HIGH"]
                assert len(high_issues) > 0, "Should detect high severity security issues"

        finally:
            # Cleanup
            Path(vulnerable_file).unlink(missing_ok=True)

    def test_type_checking_gates(self):
        """Test that type checking quality gates work."""
        # Create file with type errors
        type_error_file = "test_type_errors.py"
        with open(type_error_file, "w") as f:
            f.write("""
def function_with_type_error(x: int) -> str:
    return x + 1  # Type error: returning int, expecting str
""")

        try:
            # Type check should fail
            result = subprocess.run(
                ["mypy", type_error_file],
                capture_output=True,
                text=True,
                cwd="/root/ajul"
            )

            assert result.returncode != 0, "Type checking should fail on type errors"
            assert "error" in result.stderr.lower(), "Should report type errors"

        finally:
            # Cleanup
            Path(type_error_file).unlink(missing_ok=True)

class TestQualityGateReporting:
    """Test quality gate reporting and feedback mechanisms."""

    def test_coverage_report_generation(self):
        """Test that coverage reports are generated correctly."""
        result = subprocess.run(
            ["npm", "run", "test:coverage"],
            capture_output=True,
            text=True,
            cwd="/root/ajul"
        )

        assert result.returncode == 0, "Coverage should run successfully"

        # Check for HTML report
        html_report = Path("htmlcov/index.html")
        assert html_report.exists(), "HTML coverage report should be generated"

        # Check report content
        with open(html_report) as f:
            content = f.read()
        assert "coverage" in content.lower(), "Report should contain coverage information"

    def test_quality_metrics_collection(self):
        """Test that quality metrics are collected and reported."""
        # This would test SonarQube integration when implemented
        # For now, test that the infrastructure exists
        sonar_config = Path("sonar-project.properties")
        if sonar_config.exists():
            with open(sonar_config) as f:
                config = f.read()

            assert "sonar.projectKey" in config, "Should have project key"
            assert "sonar.sources" in config, "Should define source directories"
            assert "sonar.tests" in config, "Should define test directories"

class TestPerformanceGates:
    """Test performance-related quality gates."""

    def test_pipeline_execution_time(self):
        """Test that pipeline executes within acceptable time limits."""
        import time
        import subprocess

        start_time = time.time()

        # Run key pipeline steps
        steps = [
            ["npm", "run", "lint"],
            ["npm", "run", "test:unit"],
            ["npm", "run", "build"]
        ]

        for step in steps:
            result = subprocess.run(
                step,
                capture_output=True,
                text=True,
                cwd="/root/ajul"
            )
            assert result.returncode == 0, f"Step {' '.join(step)} should pass"

        execution_time = time.time() - start_time

        # Pipeline should complete in reasonable time (adjust threshold as needed)
        assert execution_time < 300, f"Pipeline should complete in <5 minutes, took {execution_time:.1f}s"

    def test_docker_image_size_limits(self):
        """Test that Docker images are within size limits."""
        import docker

        client = docker.from_env()

        # Check production image size
        try:
            image, _ = client.images.build(
                path=".",
                dockerfile="Dockerfile.prod",
                tag="claude-code-arena:size-test",
                rm=True
            )

            size_mb = image.attrs['Size'] / (1024 * 1024)
            assert size_mb < 500, f"Production image should be <500MB, got {size_mb:.1f}MB"

        finally:
            try:
                client.images.remove("claude-code-arena:size-test")
            except:
                pass
```

### 3.1.4 Infrastructure Integration Tests

```python
# tests/cicd/test_infrastructure_integration.py
import pytest
import requests
import subprocess
import time
import docker

class TestServiceIntegration:
    """Test that services integrate correctly."""

    def test_database_connectivity(self):
        """Test database connectivity from application."""
        # Start services
        result = subprocess.run(
            ["docker-compose", "up", "-d", "postgres"],
            capture_output=True,
            text=True,
            cwd="/root/ajul"
        )
        assert result.returncode == 0, "Postgres should start successfully"

        try:
            # Wait for database to be ready
            time.sleep(10)

            # Test connectivity
            result = subprocess.run(
                ["docker-compose", "exec", "postgres", "pg_isready", "-U", "postgres"],
                capture_output=True,
                text=True,
                cwd="/root/ajul"
            )
            assert result.returncode == 0, "Database should be ready"

        finally:
            subprocess.run(["docker-compose", "down"], cwd="/root/ajul")

    def test_redis_connectivity(self):
        """Test Redis connectivity from application."""
        # Start Redis
        result = subprocess.run(
            ["docker-compose", "up", "-d", "redis"],
            capture_output=True,
            text=True,
            cwd="/root/ajul"
        )
        assert result.returncode == 0, "Redis should start successfully"

        try:
            # Wait for Redis to be ready
            time.sleep(5)

            # Test connectivity
            result = subprocess.run(
                ["docker-compose", "exec", "redis", "redis-cli", "ping"],
                capture_output=True,
                text=True,
                cwd="/root/ajul"
            )
            assert result.returncode == 0, "Redis should respond to ping"
            assert "PONG" in result.stdout, "Redis should return PONG"

        finally:
            subprocess.run(["docker-compose", "down"], cwd="/root/ajul")

    def test_full_application_startup(self):
        """Test that full application starts and responds to health checks."""
        # Start all services
        result = subprocess.run(
            ["docker-compose", "up", "-d"],
            capture_output=True,
            text=True,
            cwd="/root/ajul"
        )
        assert result.returncode == 0, "All services should start successfully"

        try:
            # Wait for application to be ready
            time.sleep(30)

            # Test health endpoint
            max_attempts = 10
            for attempt in range(max_attempts):
                try:
                    response = requests.get("http://localhost:8000/health", timeout=10)
                    assert response.status_code == 200, f"Health check should return 200, got {response.status_code}"

                    health_data = response.json()
                    assert "status" in health_data, "Health response should include status"
                    assert health_data["status"] == "healthy", "Application should be healthy"
                    break

                except requests.exceptions.RequestException:
                    if attempt == max_attempts - 1:
                        raise
                    time.sleep(5)

        finally:
            subprocess.run(["docker-compose", "down"], cwd="/root/ajul")

class TestEnvironmentConfiguration:
    """Test environment-specific configurations."""

    def test_development_environment_config(self):
        """Test development environment configuration."""
        env_config = {}
        with open(".env.example") as f:
            for line in f:
                if "=" in line and not line.strip().startswith("#"):
                    key, value = line.strip().split("=", 1)
                    env_config[key] = value

        # Check required development configs
        required_configs = [
            "DATABASE_URL",
            "REDIS_URL",
            "SECRET_KEY",
            "DEBUG"
        ]

        for config in required_configs:
            assert config in env_config, f"Should have {config} configuration"

    def test_production_environment_secrets(self):
        """Test production environment uses secrets properly."""
        # This tests that production configuration doesn't expose sensitive data
        compose_path = Path("docker-compose.prod.yml")
        if compose_path.exists():
            with open(compose_path) as f:
                compose = yaml.safe_load(f)

            # Check that no hardcoded secrets in production compose
            compose_str = str(compose)
            sensitive_patterns = ["password", "secret", "key", "token"]

            for pattern in sensitive_patterns:
                # Should use environment variables, not hardcoded values
                lines_with_pattern = [line for line in compose_str.split('\n') if pattern in line.lower()]
                for line in lines_with_pattern:
                    assert "${" in line or "$" in line, f"Should use environment variables for {pattern}"

class TestMonitoringIntegration:
    """Test monitoring and logging integration."""

    def test_monitoring_stack_startup(self):
        """Test that monitoring stack starts correctly."""
        # Start with monitoring profile
        result = subprocess.run(
            ["docker-compose", "--profile", "monitoring", "up", "-d", "prometheus", "grafana"],
            capture_output=True,
            text=True,
            cwd="/root/ajul"
        )
        assert result.returncode == 0, "Monitoring services should start"

        try:
            # Wait for services to be ready
            time.sleep(15)

            # Test Prometheus
            try:
                response = requests.get("http://localhost:9090/-/healthy", timeout=10)
                assert response.status_code == 200, "Prometheus should be healthy"
            except requests.exceptions.RequestException:
                pytest.skip("Prometheus not available for testing")

            # Test Grafana
            try:
                response = requests.get("http://localhost:3001/api/health", timeout=10)
                assert response.status_code == 200, "Grafana should be healthy"
            except requests.exceptions.RequestException:
                pytest.skip("Grafana not available for testing")

        finally:
            subprocess.run(["docker-compose", "--profile", "monitoring", "down"], cwd="/root/ajul")
```

### 3.1.5 CLI Integration Tests

```python
# tests/cicd/test_cli_integration.py
import pytest
import subprocess
import json
from pathlib import Path

class TestClaudeCodeCLIIntegration:
    """Test Claude Code CLI integration in CI/CD environment."""

    def test_plugin_commands_available(self):
        """Test that plugin commands are available in CI environment."""
        # Check plugin metadata
        plugin_metadata = Path(".claude-plugin/manifest.json")
        if plugin_metadata.exists():
            with open(plugin_metadata) as f:
                manifest = json.load(f)

            assert "name" in manifest, "Plugin should have name"
            assert "commands" in manifest, "Plugin should define commands"
            assert len(manifest["commands"]) > 0, "Should have at least one command"

    def test_cli_commands_validation(self):
        """Test that CLI commands work correctly."""
        commands_dir = Path(".claude/commands")
        if commands_dir.exists():
            command_files = list(commands_dir.glob("*.md"))
            assert len(command_files) > 0, "Should have CLI command files"

            # Validate command file structure
            for cmd_file in command_files:
                with open(cmd_file) as f:
                    content = f.read()

                assert "##" in content, f"Command {cmd_file.name} should have description"
                assert len(content.strip()) > 50, f"Command {cmd_file.name} should have substantial content"

    def test_build_script_integration(self):
        """Test that build scripts work in CI environment."""
        # Test asset building
        result = subprocess.run(
            ["npm", "run", "build:assets"],
            capture_output=True,
            text=True,
            cwd="/root/ajul"
        )

        assert result.returncode == 0, "Asset build should succeed"

        # Check for output artifacts
        artifacts_dir = Path("dist")
        if artifacts_dir.exists():
            assert any(artifacts_dir.iterdir()), "Should generate build artifacts"

    def test_plugin_installation_validation(self):
        """Test that plugin can be installed and validated."""
        # Check plugin structure
        required_files = [
            ".claude-plugin/manifest.json",
            ".claude-plugin/context.md"
        ]

        for file_path in required_files:
            assert Path(file_path).exists(), f"Required file {file_path} should exist"

    def test_npm_script_compatibility(self):
        """Test that npm scripts work in CI environment."""
        # Test critical scripts
        critical_scripts = [
            "lint",
            "test:unit",
            "build"
        ]

        for script in critical_scripts:
            result = subprocess.run(
                ["npm", "run", script],
                capture_output=True,
                text=True,
                cwd="/root/ajul",
                timeout=120  # 2 minute timeout
            )

            assert result.returncode == 0, f"Script '{script}' should pass in CI environment"

class TestMCPServerIntegration:
    """Test MCP server integration for competition management."""

    def test_mcp_server_configuration(self):
        """Test MCP server configuration exists and is valid."""
        mcp_config = Path(".claude-plugin/mcp-server.json")
        if mcp_config.exists():
            with open(mcp_config) as f:
                config = json.load(f)

            assert "serverName" in config, "MCP server should have name"
            assert "tools" in config, "MCP server should define tools"
            assert len(config["tools"]) > 0, "Should have MCP tools defined"

    def test_competition_tools_availability(self):
        """Test competition management tools are properly defined."""
        # This would validate the competition-specific MCP tools
        tools_dir = Path(".claude-plugin/tools")
        if tools_dir.exists():
            tool_files = list(tools_dir.glob("*.json"))

            for tool_file in tool_files:
                with open(tool_file) as f:
                    tool_def = json.load(f)

                assert "name" in tool_def, f"Tool {tool_file.name} should have name"
                assert "description" in tool_def, f"Tool {tool_file.name} should have description"
```

## 3.2 Implementation Planning & Tracking (GREEN Phase)

### 3.2.1 High-Level Implementation Structure

#### GitHub Actions Workflow Architecture
```yaml
# .github/workflows/ci.yml (Primary Pipeline)
name: Claude Code Arena CI/CD Pipeline

on:
  push:
    branches: [main, develop]
  pull_request:
    branches: [main]

env:
  PYTHON_VERSION: "3.11"
  NODE_VERSION: "18"
  REGISTRY: ghcr.io
  IMAGE_NAME: ${{ github.repository }}

jobs:
  # Stage 1: Code Quality (Parallel)
  lint-and-format:
    name: Code Quality Checks
    runs-on: ubuntu-latest
    strategy:
      matrix:
        check: [python-flake8, python-black, python-mypy, js-eslint, js-prettier]
    steps:
      - name: Checkout code
        uses: actions/checkout@v4

      - name: Setup Python
        uses: actions/setup-python@v4
        with:
          python-version: ${{ env.PYTHON_VERSION }}

      - name: Setup Node.js
        uses: actions/setup-node@v4
        with:
          node-version: ${{ env.NODE_VERSION }}
          cache: 'npm'

      - name: Install dependencies
        run: |
          npm install
          pip install -r requirements.txt

      - name: Run quality checks
        run: |
          case "${{ matrix.check }}" in
            python-flake8) flake8 src/ tests/ ;;
            python-black) black --check src/ tests/ ;;
            python-mypy) mypy src/ ;;
            js-eslint) eslint scripts/ ;;
            js-prettier) prettier --check scripts/ ;;
          esac

  # Stage 1: Security Scanning (Parallel)
  security-scan:
    name: Security Vulnerability Scan
    runs-on: ubuntu-latest
    steps:
      - name: Checkout code
        uses: actions/checkout@v4

      - name: Run Python Security Scan
        uses: securecodewarrior/github-action-add-sarif@v1
        with:
          sarif-file: 'bandit-report.sarif'

      - name: Run Bandit Security Scan
        run: |
          pip install bandit
          bandit -r src/ -f sarif -o bandit-report.sarif || true

      - name: Dependency Security Scan
        run: |
          pip install safety
          safety check --json --output safety-report.json || true

  # Stage 2: Testing (Sequential after Quality Checks)
  test-coverage:
    name: Test Suite with Coverage
    runs-on: ubuntu-latest
    needs: [lint-and-format, security-scan]
    strategy:
      matrix:
        test-type: [unit, integration, e2e]
    steps:
      - name: Checkout code
        uses: actions/checkout@v4

      - name: Setup Python
        uses: actions/setup-python@v4
        with:
          python-version: ${{ env.PYTHON_VERSION }}

      - name: Setup Node.js
        uses: actions/setup-node@v4
        with:
          node-version: ${{ env.NODE_VERSION }}
          cache: 'npm'

      - name: Install dependencies
        run: |
          npm install
          pip install -r requirements.txt

      - name: Start Services
        run: |
          docker-compose up -d postgres redis

      - name: Run Tests
        run: |
          case "${{ matrix.test-type }}" in
            unit) pytest tests/unit/ -v --cov=src --cov-report=xml ;;
            integration) pytest tests/integration/ -v ;;
            e2e) pytest tests/e2e/ -v ;;
          esac

      - name: Upload Coverage Reports
        uses: codecov/codecov-action@v3
        with:
          file: ./coverage.xml
          flags: ${{ matrix.test-type }}

  # Stage 3: Build (Sequential after Tests)
  build-packages:
    name: Build Application Packages
    runs-on: ubuntu-latest
    needs: test-coverage
    outputs:
      image-digest: ${{ steps.build.outputs.digest }}
      image-tag: ${{ steps.meta.outputs.tags }}
    steps:
      - name: Checkout code
        uses: actions/checkout@v4

      - name: Set up Docker Buildx
        uses: docker/setup-buildx-action@v3

      - name: Log in to Container Registry
        uses: docker/login-action@v3
        with:
          registry: ${{ env.REGISTRY }}
          username: ${{ github.actor }}
          password: ${{ secrets.GITHUB_TOKEN }}

      - name: Extract metadata
        id: meta
        uses: docker/metadata-action@v5
        with:
          images: ${{ env.REGISTRY }}/${{ env.IMAGE_NAME }}
          tags: |
            type=ref,event=branch
            type=ref,event=pr
            type=sha,prefix={{branch}}-
            type=raw,value=latest,enable={{is_default_branch}}

      - name: Build and push Docker image
        id: build
        uses: docker/build-push-action@v5
        with:
          context: .
          file: ./Dockerfile.prod
          push: true
          tags: ${{ steps.meta.outputs.tags }}
          labels: ${{ steps.meta.outputs.labels }}
          cache-from: type=gha
          cache-to: type=gha,mode=max
          platforms: linux/amd64,linux/arm64

  # Stage 4: Quality Gates (Sequential after Build)
  quality-gates:
    name: Quality Gates Validation
    runs-on: ubuntu-latest
    needs: build-packages
    steps:
      - name: Checkout code
        uses: actions/checkout@v4

      - name: SonarQube Scan
        uses: sonarqube-quality-gate-action@master
        env:
          SONAR_TOKEN: ${{ secrets.SONAR_TOKEN }}

      - name: Docker Security Scan
        uses: aquasecurity/trivy-action@master
        with:
          image-ref: ${{ needs.build-packages.outputs.image-tag }}
          format: 'sarif'
          output: 'trivy-results.sarif'

      - name: Upload Trivy scan results
        uses: github/codeql-action/upload-sarif@v2
        with:
          sarif_file: 'trivy-results.sarif'

  # Stage 5: Deploy to Staging (Conditional)
  deploy-staging:
    name: Deploy to Staging
    runs-on: ubuntu-latest
    needs: quality-gates
    if: github.ref == 'refs/heads/main' && github.event_name == 'push'
    environment: staging
    steps:
      - name: Deploy to Staging
        run: |
          echo "Deploying to staging environment"
          # Deployment logic here

  # Stage 6: Integration Tests (Post-Deployment)
  integration-tests:
    name: Post-Deployment Integration Tests
    runs-on: ubuntu-latest
    needs: deploy-staging
    if: github.ref == 'refs/heads/main' && github.event_name == 'push'
    steps:
      - name: Run Integration Tests
        run: |
          echo "Running integration tests against staging"
          # Integration test logic here

# .github/workflows/deploy.yml (Deployment Pipeline)
name: Deploy to Production

on:
  workflow_run:
    workflows: ["Claude Code Arena CI/CD Pipeline"]
    types: [completed]
    branches: [main]

jobs:
  deploy-production:
    name: Deploy to Production
    runs-on: ubuntu-latest
    if: ${{ github.event.workflow_run.conclusion == 'success' }}
    environment:
      name: production
      url: https://claude-code-arena.com
    steps:
      - name: Deploy to Production
        run: |
          echo "Deploying to production environment"
          # Production deployment logic here
```

#### Multi-Stage Production Docker Configuration
```dockerfile
# Dockerfile.prod (Multi-Stage Production Build)
# Stage 1: Base Build Stage
FROM python:3.11-slim as base

# Set environment variables for production
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    DEBIAN_FRONTEND=noninteractive \
    PYTHONPATH="/app"

# Install system dependencies for build
RUN apt-get update && apt-get install -y \
    build-essential \
    libpq-dev \
    && rm -rf /var/lib/apt/lists/*

# Stage 2: Dependencies Stage
FROM base as dependencies

# Create app directory
WORKDIR /app

# Copy requirements files
COPY requirements.txt requirements-dev.txt ./

# Install Python dependencies
RUN pip install --upgrade pip && \
    pip install -r requirements.txt && \
    pip install gunicorn

# Stage 3: Node.js Assets Stage
FROM node:18-alpine as assets

WORKDIR /app

# Copy package files
COPY package*.json ./

# Install Node.js dependencies
RUN npm ci --only=production && npm cache clean --force

# Copy source and build assets
COPY . .

# Build application assets
RUN npm run build:assets

# Stage 4: Production Runtime Stage
FROM base as production

# Install runtime-only dependencies
RUN apt-get update && apt-get install -y \
    libpq5 \
    curl \
    && rm -rf /var/lib/apt/lists/* \
    && apt-get clean

# Create app user
RUN adduser --disabled-password --gecos "" --shell /bin/bash app

# Create app directory
WORKDIR /app

# Copy Python dependencies from dependencies stage
COPY --from=dependencies /usr/local/lib/python3.11/site-packages /usr/local/lib/python3.11/site-packages
COPY --from=dependencies /usr/local/bin /usr/local/bin

# Copy built assets from assets stage
COPY --from=assets /app/dist ./dist

# Copy application code
COPY src/ ./src/
COPY scripts/ ./scripts/
COPY requirements.txt ./
COPY .claude/ ./.claude/
COPY .claude-plugin/ ./.claude-plugin/

# Create necessary directories
RUN mkdir -p logs uploads temp && \
    chown -R app:app /app

# Switch to non-root user
USER app

# Health check
HEALTHCHECK --interval=30s --timeout=30s --start-period=5s --retries=3 \
    CMD curl -f http://localhost:8000/health || exit 1

# Expose port
EXPOSE 8000

# Default command
CMD ["gunicorn", "src.main:app", "-w", "4", "-k", "uvicorn.workers.UvicornWorker", "-b", "0.0.0.0:8000"]
```

#### Production Docker Compose Configuration
```yaml
# docker-compose.prod.yml (Production Environment)
version: '3.8'

services:
  # PostgreSQL Database (Production)
  postgres:
    image: postgres:15-alpine
    container_name: claude-arena-postgres-prod
    environment:
      POSTGRES_DB: ${DATABASE_NAME}
      POSTGRES_USER: ${DATABASE_USER}
      POSTGRES_PASSWORD: ${DATABASE_PASSWORD}
      POSTGRES_INITDB_ARGS: "--encoding=UTF-8"
    volumes:
      - postgres_data_prod:/var/lib/postgresql/data
      - ./backups:/backups
    networks:
      - arena-network
    restart: unless-stopped
    deploy:
      resources:
        limits:
          memory: 2G
          cpus: '1.0'
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U ${DATABASE_USER}"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 40s

  # Redis Cache (Production with Persistence)
  redis:
    image: redis:7-alpine
    container_name: claude-arena-redis-prod
    command: >
      redis-server
      --appendonly yes
      --requirepass ${REDIS_PASSWORD}
      --maxmemory 512mb
      --maxmemory-policy allkeys-lru
    volumes:
      - redis_data_prod:/data
    networks:
      - arena-network
    restart: unless-stopped
    deploy:
      resources:
        limits:
          memory: 512M
          cpus: '0.5'
    healthcheck:
      test: ["CMD", "redis-cli", "--no-auth-warning", "ping"]
      interval: 30s
      timeout: 10s
      retries: 3

  # FastAPI Application (Production)
  api:
    image: ${REGISTRY}/${IMAGE_NAME}:${TAG:-latest}
    container_name: claude-arena-api-prod
    environment:
      - DATABASE_URL=postgresql://${DATABASE_USER}:${DATABASE_PASSWORD}@postgres:5432/${DATABASE_NAME}
      - REDIS_URL=redis://:${REDIS_PASSWORD}@redis:6379/0
      - SECRET_KEY=${SECRET_KEY}
      - DEBUG=false
      - ENVIRONMENT=production
      - LOG_LEVEL=INFO
      - WORKERS=4
    volumes:
      - uploads:/app/uploads
      - logs:/app/logs
    networks:
      - arena-network
    depends_on:
      postgres:
        condition: service_healthy
      redis:
        condition: service_healthy
    restart: unless-stopped
    deploy:
      replicas: 2
      resources:
        limits:
          memory: 1G
          cpus: '0.5'
      restart_policy:
        condition: on-failure
        delay: 5s
        max_attempts: 3
        window: 120s
    healthcheck:
      test: ["CMD-SHELL", "curl -f http://localhost:8000/health || exit 1"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 40s

  # Nginx Reverse Proxy
  nginx:
    image: nginx:alpine
    container_name: claude-arena-nginx-prod
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./nginx/nginx.conf:/etc/nginx/nginx.conf:ro
      - ./nginx/ssl:/etc/nginx/ssl:ro
      - logs:/var/log/nginx
    networks:
      - arena-network
    depends_on:
      - api
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "wget", "--quiet", "--tries=1", "--spider", "http://localhost/health"]
      interval: 30s
      timeout: 10s
      retries: 3

  # Prometheus Monitoring
  prometheus:
    image: prom/prometheus:latest
    container_name: claude-arena-prometheus-prod
    command:
      - '--config.file=/etc/prometheus/prometheus.yml'
      - '--storage.tsdb.path=/prometheus'
      - '--web.console.libraries=/etc/prometheus/console_libraries'
      - '--web.console.templates=/etc/prometheus/consoles'
      - '--storage.tsdb.retention.time=200h'
      - '--web.enable-lifecycle'
    volumes:
      - ./monitoring/prometheus.yml:/etc/prometheus/prometheus.yml:ro
      - prometheus_data_prod:/prometheus
    networks:
      - arena-network
    restart: unless-stopped
    deploy:
      resources:
        limits:
          memory: 512M
          cpus: '0.5'

  # Grafana Dashboard
  grafana:
    image: grafana/grafana:latest
    container_name: claude-arena-grafana-prod
    environment:
      - GF_SECURITY_ADMIN_PASSWORD=${GRAFANA_PASSWORD}
      - GF_USERS_ALLOW_SIGN_UP=false
      - GF_INSTALL_PLUGINS=grafana-piechart-panel
    volumes:
      - grafana_data_prod:/var/lib/grafana
      - ./monitoring/grafana/dashboards:/etc/grafana/provisioning/dashboards:ro
      - ./monitoring/grafana/datasources:/etc/grafana/provisioning/datasources:ro
    networks:
      - arena-network
    depends_on:
      - prometheus
    restart: unless-stopped

networks:
  arena-network:
    driver: bridge
    ipam:
      config:
        - subnet: 172.21.0.0/16

volumes:
  postgres_data_prod:
    driver: local
  redis_data_prod:
    driver: local
  grafana_data_prod:
    driver: local
  prometheus_data_prod:
    driver: local
```

### 3.2.2 Quality Gates Implementation Strategy

#### SonarQube Integration Configuration
```properties
# sonar-project.properties
sonar.projectKey=claude-code-arena
sonar.organization=claude-code-arena

# Project metadata
sonar.projectName=Claude Code Arena
sonar.projectVersion=1.0.0

# Source and test directories
sonar.sources=src
sonar.tests=tests
sonar.inclusions=**/*.py,**/*.js,**/*.ts
sonar.exclusions=**/node_modules/**,**/venv/**,**/dist/**,**/build/**

# Coverage reporting
sonar.python.coverage.reportPaths=coverage.xml
sonar.javascript.lcov.reportPaths=coverage/lcov.info

# Quality gate thresholds
sonar.qualitygate.wait=true

# Language-specific settings
sonar.python.bandit.reportPaths=bandit-report.json
sonar.python.pylint.reportPaths=pylint-report.txt

# Duplicate detection
sonar.cpd.exclusions=tests/**,migrations/**

# Size metrics
sonar.size.metric=lines
```

#### Security Scanning Integration
```yaml
# .github/workflows/security.yml (Dedicated Security Pipeline)
name: Security Scanning

on:
  schedule:
    - cron: '0 2 * * *'  # Daily at 2 AM
  push:
    branches: [main]
  pull_request:
    branches: [main]

jobs:
  security-scan:
    name: Comprehensive Security Scan
    runs-on: ubuntu-latest
    steps:
      - name: Checkout code
        uses: actions/checkout@v4

      - name: Setup Python
        uses: actions/setup-python@v4
        with:
          python-version: "3.11"

      - name: Install security tools
        run: |
          pip install bandit safety semgrep

      - name: Run Bandit Security Scan
        run: |
          bandit -r src/ -f json -o bandit-report.json || true

      - name: Run Safety Dependency Scan
        run: |
          safety check --json --output safety-report.json || true

      - name: Run Semgrep Static Analysis
        uses: semgrep/semgrep-action@v1
        with:
          config: >-
            p/security-audit
            p/secrets
            p/python

      - name: Docker Image Security Scan
        uses: aquasecurity/trivy-action@master
        with:
          image-ref: ${{ env.REGISTRY }}/${{ env.IMAGE_NAME }}:latest
          format: 'sarif'
          output: 'trivy-results.sarif'

      - name: Upload Security Scan Results
        uses: github/codeql-action/upload-sarif@v2
        with:
          sarif_file: 'trivy-results.sarif'

      - name: Create Security Report
        run: |
          python scripts/generate-security-report.py

      - name: Comment PR with Security Results
        if: github.event_name == 'pull_request'
        uses: actions/github-script@v6
        with:
          script: |
            const fs = require('fs');
            const securityReport = JSON.parse(fs.readFileSync('security-report.json', 'utf8'));

            const comment = `## 🔒 Security Scan Results

            - **Bandit Issues**: ${securityReport.bandit.issues} found
            - **Safety Vulnerabilities**: ${securityReport.safety.vulnerabilities} found
            - **Docker Vulnerabilities**: ${securityReport.docker.vulnerabilities} found

            ${securityReport.critical_issues > 0 ? '⚠️ **Critical issues found - Please review**' : '✅ **No critical issues**'}
            `;

            github.rest.issues.createComment({
              issue_number: context.issue.number,
              owner: context.repo.owner,
              repo: context.repo.repo,
              body: comment
            });
```

### 3.2.3 Performance and Maintainability Considerations

#### Performance Optimization Strategy

**Pipeline Performance:**
```yaml
# Optimized GitHub Actions with caching and parallelization
name: Optimized CI/CD Pipeline

# Aggressive caching strategy
- name: Cache Python dependencies
  uses: actions/cache@v3
  with:
    path: |
      ~/.cache/pip
      ~/.local/share/virtualenvs
    key: ${{ runner.os }}-python-${{ hashFiles('**/requirements*.txt') }}
    restore-keys: |
      ${{ runner.os }}-python-

- name: Cache Node.js dependencies
  uses: actions/cache@v3
  with:
    path: |
      ~/.npm
      node_modules
    key: ${{ runner.os }}-node-${{ hashFiles('**/package-lock.json') }}
    restore-keys: |
      ${{ runner.os }}-node-

# Parallel test execution with sharding
- name: Run Tests in Parallel
  run: |
    pytest tests/ \
      -n auto \
      --dist worksteal \
      --cov=src \
      --cov-report=xml \
      --junit-xml=test-results.xml
```

**Resource Optimization:**
```yaml
# Resource limits and monitoring for Docker containers
deploy:
  resources:
    limits:
      memory: 1G
      cpus: '0.5'
    reservations:
      memory: 512M
      cpus: '0.25'
```

#### Maintainability Considerations

**Modular Pipeline Structure:**
```yaml
# Reusable workflow components
name: Reusable CI Components

on:
  workflow_call:
    inputs:
      python-version:
        required: false
        type: string
        default: '3.11'
      node-version:
        required: false
        type: string
        default: '18'

jobs:
  test:
    uses: ./.github/workflows/reusable-test.yml
    with:
      python-version: ${{ inputs.python-version }}
      node-version: ${{ inputs.node-version }}
```

**Infrastructure as Code:**
```yaml
# Kubernetes manifests for production deployment
apiVersion: apps/v1
kind: Deployment
metadata:
  name: claude-code-arena-api
spec:
  replicas: 3
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxSurge: 1
      maxUnavailable: 0
  selector:
    matchLabels:
      app: claude-code-arena-api
  template:
    metadata:
      labels:
        app: claude-code-arena-api
    spec:
      containers:
      - name: api
        image: ${REGISTRY}/${IMAGE_NAME}:${TAG}
        resources:
          requests:
            memory: "256Mi"
            cpu: "250m"
          limits:
            memory: "512Mi"
            cpu: "500m"
        livenessProbe:
          httpGet:
            path: /health
            port: 8000
          initialDelaySeconds: 30
          periodSeconds: 10
        readinessProbe:
          httpGet:
            path: /health
            port: 8000
          initialDelaySeconds: 5
          periodSeconds: 5
```

### 3.2.4 Risk Assessment and Mitigation Strategies

#### Technical Risks and Mitigations

**1. Pipeline Performance Risks**
```yaml
# Risk: Pipeline execution timeout
# Mitigation: Parallel execution and caching

strategy:
  matrix:
    test-suite: [unit, integration, e2e]
  fail-fast: false

# Timeout handling
timeout-minutes: 30
```

**2. Security Risks**
```yaml
# Risk: Container vulnerabilities
# Mitigation: Multi-stage builds and security scanning

# Multi-stage Dockerfile with minimal attack surface
FROM python:3.11-slim as base
# Only install runtime dependencies in final stage

# Regular security scanning
- name: Trivy Security Scan
  uses: aquasecurity/trivy-action@master
  with:
    severity: 'CRITICAL,HIGH'
```

**3. Deployment Risks**
```yaml
# Risk: Deployment downtime
# Mitigation: Blue-green deployment and health checks

strategy:
  type: RollingUpdate
  rollingUpdate:
    maxSurge: 1
    maxUnavailable: 0

# Comprehensive health checks
livenessProbe:
  httpGet:
    path: /health
    port: 8000
  initialDelaySeconds: 30
  periodSeconds: 10
readinessProbe:
  httpGet:
    path: /ready
    port: 8000
  initialDelaySeconds: 5
  periodSeconds: 5
```

**4. Data Loss Risks**
```yaml
# Risk: Database corruption during deployment
# Mitigation: Automated backups and migration safety

- name: Database Backup
  run: |
    pg_dump $DATABASE_URL > backup-$(date +%Y%m%d-%H%M%S).sql

- name: Safe Database Migration
  run: |
    # Run migrations with rollback capability
    alembic upgrade head --sql > migration.sql
    # Review migration before applying
```

### 3.2.5 Success Metrics and Validation Criteria

#### Quantitative Success Metrics
```yaml
# Performance thresholds
performance_metrics:
  pipeline_execution_time: "< 5 minutes"
  test_execution_time: "< 2 minutes"
  docker_build_time: "< 3 minutes"
  deployment_time: "< 10 minutes"

# Quality thresholds
quality_metrics:
  test_coverage: ">= 90%"
  code_quality: "SonarQube Quality Gate PASS"
  security_vulnerabilities: "0 HIGH, <5 MEDIUM"
  performance_regression: "< 5%"

# Reliability metrics
reliability_metrics:
  deployment_success_rate: ">= 99%"
  uptime_during_deployment: "100%"
  rollback_success_rate: "100%"
  mean_time_to_recovery: "< 5 minutes"
```

#### Validation Test Scenarios
```python
# End-to-end validation tests
class TestProductionDeployment:
    def test_blue_green_deployment(self):
        """Test blue-green deployment works correctly."""

    def test_zero_downtime_deployment(self):
        """Test deployment maintains service availability."""

    def test_rollback_mechanism(self):
        """Test rollback works on deployment failure."""

    def test_health_checks_post_deployment(self):
        """Test all health checks pass after deployment."""

    def test_performance_no_regression(self):
        """Test performance doesn't regress after deployment."""
```

## Implementation Timeline and Tracking

### Phase 1: Foundation (Days 1-2)
- [x] Project structure analysis complete
- [x] Test strategy design (RED phase) complete
- [ ] Create failing tests for GitHub Actions workflows
- [ ] Create failing tests for production Docker configuration
- [ ] Create failing tests for quality gates enforcement

### Phase 2: Core Implementation (Days 3-4)
- [ ] Implement GitHub Actions workflows (GREEN phase)
- [ ] Create production Docker configuration
- [ ] Set up basic quality gates
- [ ] Make all failing tests pass

### Phase 3: Optimization and Security (Days 5-6)
- [ ] Optimize pipeline performance (REFACTOR phase)
- [ ] Enhance security scanning and vulnerability detection
- [ ] Add comprehensive monitoring and alerting
- [ ] Implement advanced deployment strategies

### Phase 4: Documentation and Validation (Day 7)
- [ ] Create comprehensive documentation
- [ ] Validate all acceptance criteria
- [ ] Performance testing and optimization
- [ ] Security audit and compliance verification

This comprehensive plan provides a structured, TDD-based approach to implementing production-ready CI/CD infrastructure for the Claude Code Arena project, ensuring robustness, security, and maintainability while meeting all specified acceptance criteria.

---

**Plan Status:** ✅ Complete - Ready for Implementation Phase
**Next Action:** Begin RED phase with failing test creation
**Quality Gates:** All tests must pass with 90%+ coverage before progression
**Security Requirements:** Zero high-severity vulnerabilities mandatory
**Performance Targets:** <5 minute pipeline execution time required