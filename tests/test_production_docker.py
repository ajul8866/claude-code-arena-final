"""
Test cases for Production Docker configuration.
Tests follow TDD principles - initially failing (RED phase) since production Docker infrastructure doesn't exist yet.
"""

import pytest
import subprocess
import os
import json
import yaml
from pathlib import Path


class TestProductionDockerConfiguration:
    """Test suite for production Docker setup and configuration."""

    def test_production_dockerfile_exists(self):
        """Test that production Dockerfile exists."""
        dockerfile_path = Path("Dockerfile")

        # This should fail initially (RED phase)
        assert dockerfile_path.exists(), "Production Dockerfile should exist"
        assert dockerfile_path.is_file(), "Dockerfile should be a file"

    def test_production_dockerfile_multistage_build(self):
        """Test that production Dockerfile uses multi-stage builds."""
        dockerfile_path = Path("Dockerfile")

        # This should fail initially (RED phase)
        assert dockerfile_path.exists(), "Production Dockerfile should exist"

        with open(dockerfile_path, 'r') as f:
            dockerfile_content = f.read()

        # Should have multiple FROM statements (multi-stage build)
        from_count = dockerfile_content.count("FROM ")
        assert from_count >= 2, f"Dockerfile should use multi-stage builds (found {from_count} FROM statements)"

        # Should have final stage with production optimizations
        assert "AS production" in dockerfile_content or "final" in dockerfile_content.lower(), "Should define production stage"

    def test_production_dockerfile_security_hardening(self):
        """Test that production Dockerfile includes security hardening."""
        dockerfile_path = Path("Dockerfile")

        # This should fail initially (RED phase)
        assert dockerfile_path.exists(), "Production Dockerfile should exist"

        with open(dockerfile_path, 'r') as f:
            dockerfile_content = f.read()

        # Should include security best practices
        security_features = [
            "USER appuser",
            "RUN addgroup",
            "RUN adduser",
            "COPY --chown=",
            "HEALTHCHECK",
            "ENV NODE_ENV=production",
            "ENV PYTHONUNBUFFERED=1"
        ]

        has_security_feature = any(feature in dockerfile_content for feature in security_features)
        assert has_security_feature, "Dockerfile should include security hardening features"

    def test_production_dockerfile_optimization(self):
        """Test that production Dockerfile includes optimization features."""
        dockerfile_path = Path("Dockerfile")

        # This should fail initially (RED phase)
        assert dockerfile_path.exists(), "Production Dockerfile should exist"

        with open(dockerfile_path, 'r') as f:
            dockerfile_content = f.read()

        # Should include optimization features
        optimization_features = [
            "--no-cache",
            "--mount=type=cache",
            "npm ci --only=production",
            "pip install --no-cache-dir",
            "COPY package*.json ./",
            "RUN npm run build",
            "FROM node:alpine",
            "FROM python:alpine"
        ]

        has_optimization = any(feature in dockerfile_content for feature in optimization_features)
        assert has_optimization, "Dockerfile should include build optimizations"

    def test_production_docker_compose_exists(self):
        """Test that production docker-compose configuration exists."""
        docker_compose_path = Path("docker-compose.prod.yml")

        # This should fail initially (RED phase)
        assert docker_compose_path.exists(), "Production docker-compose.yml should exist"

        try:
            with open(docker_compose_path, 'r') as f:
                compose_config = yaml.safe_load(f)
            assert compose_config is not None, "Docker Compose file should be valid YAML"
        except yaml.YAMLError as e:
            pytest.fail(f"Docker Compose YAML has invalid syntax: {e}")

    def test_production_docker_compose_services(self):
        """Test that production docker-compose defines required services."""
        docker_compose_path = Path("docker-compose.prod.yml")

        # This should fail initially (RED phase)
        assert docker_compose_path.exists(), "Production docker-compose.yml should exist"

        with open(docker_compose_path, 'r') as f:
            compose_config = yaml.safe_load(f)

        assert "services" in compose_config, "Should define services section"
        services = compose_config["services"]

        # Should define core production services
        required_services = [
            "app",
            "postgres",
            "redis"
        ]

        for service in required_services:
            assert service in services, f"Should define {service} service"

    def test_production_database_configuration(self):
        """Test that production database configuration is secure."""
        docker_compose_path = Path("docker-compose.prod.yml")

        # This should fail initially (RED phase)
        assert docker_compose_path.exists(), "Production docker-compose.yml should exist"

        with open(docker_compose_path, 'r') as f:
            compose_config = yaml.safe_load(f)

        services = compose_config.get("services", {})
        postgres_service = services.get("postgres", {})

        # Should use environment variables for database configuration
        assert "environment" in postgres_service, "Postgres service should use environment variables"

        env_vars = postgres_service["environment"]
        required_env_vars = [
            "POSTGRES_USER",
            "POSTGRES_PASSWORD",
            "POSTGRES_DB"
        ]

        for env_var in required_env_vars:
            assert env_var in env_vars, f"Should define {env_var} environment variable"

        # Should reference secrets for sensitive data
        env_values = list(env_vars.values())
        has_secret_reference = any("${" in str(value) for value in env_values)
        assert has_secret_reference, "Should use secrets for sensitive configuration"

    def test_production_redis_configuration(self):
        """Test that production Redis configuration is optimized."""
        docker_compose_path = Path("docker-compose.prod.yml")

        # This should fail initially (RED phase)
        assert docker_compose_path.exists(), "Production docker-compose.yml should exist"

        with open(docker_compose_path, 'r') as f:
            compose_config = yaml.safe_load(f)

        services = compose_config.get("services", {})
        redis_service = services.get("redis", {})

        # Should use official Redis image with proper configuration
        assert "image" in redis_service, "Redis service should define image"
        assert "redis" in redis_service["image"], "Should use official Redis image"

        # Should have persistence configuration
        assert "volumes" in redis_service, "Redis service should define volumes for persistence"

    def test_production_app_service_configuration(self):
        """Test that production app service is properly configured."""
        docker_compose_path = Path("docker-compose.prod.yml")

        # This should fail initially (RED phase)
        assert docker_compose_path.exists(), "Production docker-compose.yml should exist"

        with open(docker_compose_path, 'r') as f:
            compose_config = yaml.safe_load(f)

        services = compose_config.get("services", {})
        app_service = services.get("app", {})

        # Should build from Dockerfile
        assert "build" in app_service or "image" in app_service, "App service should define build context or image"

        # Should expose correct ports
        assert "ports" in app_service, "App service should define port mappings"
        ports = app_service["ports"]
        assert any("8000" in str(port) for port in ports), "Should expose application on port 8000"

        # Should depend on database services
        assert "depends_on" in app_service, "App service should define dependencies"
        dependencies = app_service["depends_on"]
        assert "postgres" in dependencies, "Should depend on postgres service"
        assert "redis" in dependencies, "Should depend on redis service"

    def test_production_health_checks(self):
        """Test that production services include health checks."""
        docker_compose_path = Path("docker-compose.prod.yml")

        # This should fail initially (RED phase)
        assert docker_compose_path.exists(), "Production docker-compose.yml should exist"

        with open(docker_compose_path, 'r') as f:
            compose_config = yaml.safe_load(f)

        services = compose_config.get("services", {})

        # At least app service should have health check
        app_service = services.get("app", {})
        postgres_service = services.get("postgres", {})

        has_health_check = (
            ("healthcheck" in app_service) or
            ("healthcheck" in postgres_service)
        )

        assert has_health_check, "At least one service should define health check"

    def test_production_network_configuration(self):
        """Test that production docker-compose includes network configuration."""
        docker_compose_path = Path("docker-compose.prod.yml")

        # This should fail initially (RED phase)
        assert docker_compose_path.exists(), "Production docker-compose.yml should exist"

        with open(docker_compose_path, 'r') as f:
            compose_config = yaml.safe_load(f)

        # Should define networks for service isolation
        has_networks = "networks" in compose_config
        assert has_networks, "Should define networks for service isolation"

        if has_networks:
            networks = compose_config["networks"]
            assert len(networks) > 0, "Should define at least one network"

    def test_production_volume_configuration(self):
        """Test that production docker-compose includes persistent volumes."""
        docker_compose_path = Path("docker-compose.prod.yml")

        # This should fail initially (RED phase)
        assert docker_compose_path.exists(), "Production docker-compose.yml should exist"

        with open(docker_compose_path, 'r') as f:
            compose_config = yaml.safe_load(f)

        # Should define volumes for data persistence
        has_volumes = "volumes" in compose_config
        assert has_volumes, "Should define top-level volumes section"

        if has_volumes:
            volumes = compose_config["volumes"]
            assert len(volumes) > 0, "Should define at least one persistent volume"

    def test_production_environment_file_exists(self):
        """Test that production environment file exists."""
        env_file_path = Path(".env.prod")

        # This should fail initially (RED phase)
        assert env_file_path.exists(), "Production environment file should exist"

        with open(env_file_path, 'r') as f:
            env_content = f.read()

        # Should contain essential production environment variables
        required_vars = [
            "NODE_ENV=production",
            "DATABASE_URL",
            "REDIS_URL",
            "SECRET_KEY"
        ]

        has_required_var = any(var in env_content for var in required_vars)
        assert has_required_var, "Should contain essential production environment variables"

    def test_dockerignore_exists(self):
        """Test that .dockerignore file exists and is properly configured."""
        dockerignore_path = Path(".dockerignore")

        # This should fail initially (RED phase)
        assert dockerignore_path.exists(), ".dockerignore file should exist"

        with open(dockerignore_path, 'r') as f:
            dockerignore_content = f.read()

        # Should exclude development files
        excluded_patterns = [
            "node_modules",
            "__pycache__",
            ".git",
            ".pytest_cache",
            "*.pyc",
            ".env",
            "tests/",
            "docs/"
        ]

        for pattern in excluded_patterns:
            assert pattern in dockerignore_content, f"Should exclude {pattern} from Docker build"

    def test_production_docker_security_scan_compatible(self):
        """Test that production Docker configuration is compatible with security scanning."""
        dockerfile_path = Path("Dockerfile")

        # This should fail initially (RED phase)
        assert dockerfile_path.exists(), "Production Dockerfile should exist"

        with open(dockerfile_path, 'r') as f:
            dockerfile_content = f.read()

        # Should use specific base image versions (no latest)
        latest_patterns = ["FROM node:latest", "FROM python:latest", "FROM ubuntu:latest"]
        has_latest = any(pattern in dockerfile_content for pattern in latest_patterns)
        assert not has_latest, "Should not use 'latest' tags for security scanning compatibility"

        # Should use minimal base images where possible
        minimal_images = ["alpine", "slim", "distroless"]
        has_minimal = any(image in dockerfile_content for image in minimal_images)
        # This is optional but recommended
        # assert has_minimal, "Should use minimal base images for security"

    def test_production_container_resource_limits(self):
        """Test that production containers define resource limits."""
        docker_compose_path = Path("docker-compose.prod.yml")

        # This should fail initially (RED phase)
        assert docker_compose_path.exists(), "Production docker-compose.yml should exist"

        with open(docker_compose_path, 'r') as f:
            compose_config = yaml.safe_load(f)

        services = compose_config.get("services", {})
        app_service = services.get("app", {})

        # Should define resource limits for production
        has_resource_limits = (
            "deploy" in app_service or
            "mem_limit" in app_service or
            "cpus" in app_service
        )

        assert has_resource_limits, "App service should define resource limits for production"

    def test_production_logging_configuration(self):
        """Test that production containers have proper logging configuration."""
        docker_compose_path = Path("docker-compose.prod.yml")

        # This should fail initially (RED phase)
        assert docker_compose_path.exists(), "Production docker-compose.yml should exist"

        with open(docker_compose_path, 'r') as f:
            compose_config = yaml.safe_load(f)

        services = compose_config.get("services", {})

        # At least one service should have logging configuration
        has_logging_config = False
        for service_name, service_config in services.items():
            if "logging" in service_config:
                has_logging_config = True
                break

        assert has_logging_config, "At least one service should define logging configuration"

    def test_production_restart_policy(self):
        """Test that production containers define restart policies."""
        docker_compose_path = Path("docker-compose.prod.yml")

        # This should fail initially (RED phase)
        assert docker_compose_path.exists(), "Production docker-compose.yml should exist"

        with open(docker_compose_path, 'r') as f:
            compose_config = yaml.safe_load(f)

        services = compose_config.get("services", {})
        app_service = services.get("app", {})

        # Should define restart policy for production
        assert "restart" in app_service, "App service should define restart policy"
        restart_policy = app_service["restart"]
        assert restart_policy in ["always", "unless-stopped", "on-failure"], f"Should use appropriate restart policy: {restart_policy}"

    def test_docker_build_script_exists(self):
        """Test that Docker build script for production exists."""
        build_script_path = Path("scripts/build-prod.sh")

        # This should fail initially (RED phase)
        assert build_script_path.exists(), "Production build script should exist"
        assert os.access(build_script_path, os.X_OK), "build-prod.sh should be executable"

        with open(build_script_path, 'r') as f:
            script_content = f.read()

        # Should include Docker build commands
        assert "docker build" in script_content, "Script should include Docker build command"
        assert "docker-compose" in script_content, "Script should include Docker Compose commands"

    def test_docker_deployment_script_exists(self):
        """Test that Docker deployment script for production exists."""
        deploy_script_path = Path("scripts/deploy-prod.sh")

        # This should fail initially (RED phase)
        assert deploy_script_path.exists(), "Production deployment script should exist"
        assert os.access(deploy_script_path, os.X_OK), "deploy-prod.sh should be executable"

        with open(deploy_script_path, 'r') as f:
            script_content = f.read()

        # Should include deployment commands
        assert "docker-compose" in script_content, "Script should include Docker Compose commands"
        assert "up" in script_content or "deploy" in script_content, "Script should include deployment commands"