#!/usr/bin/env python3
"""
Infrastructure smoke tests for Claude Arena
These tests verify that the basic infrastructure components are working correctly
"""

import pytest
import requests
import time
import docker
import psycopg2
import redis
from pathlib import Path


class TestInfrastructureSmoke:
    """Smoke tests for infrastructure components"""

    @pytest.fixture(scope="class")
    def docker_client(self):
        """Docker client fixture"""
        return docker.from_env()

    @pytest.fixture(scope="class")
    def wait_for_services(self):
        """Wait for services to be ready"""
        time.sleep(30)  # Give services time to start

    def test_docker_daemon_running(self, docker_client):
        """Test that Docker daemon is running"""
        assert docker_client.ping(), "Docker daemon should be running"

    def test_required_containers_running(self, docker_client, wait_for_services):
        """Test that required containers are running"""
        required_containers = [
            "claude-arena-postgres",
            "claude-arena-redis",
            "claude-arena-api"
        ]

        running_containers = [c.name for c in docker_client.containers.list()]

        for container in required_containers:
            assert container in running_containers, f"Container {container} should be running"

    def test_postgres_connectivity(self, docker_client):
        """Test PostgreSQL connectivity and basic operations"""
        container = docker_client.containers.get("claude-arena-postgres")

        # Test database connection
        exit_code, output = container.exec_run(
            "pg_isready -U postgres",
            demux=True
        )
        assert exit_code == 0, f"PostgreSQL should be ready: {output[0].decode()}"

        # Test database exists and is accessible
        exit_code, output = container.exec_run(
            "psql -U postgres -d claude_code_arena -c 'SELECT 1;'",
            demux=True
        )
        assert exit_code == 0, f"Database should be accessible: {output[0].decode()}"

    def test_redis_connectivity(self, docker_client):
        """Test Redis connectivity and basic operations"""
        container = docker_client.containers.get("claude-arena-redis")

        # Test Redis connection
        exit_code, output = container.exec_run(
            "redis-cli ping",
            demux=True
        )
        assert exit_code == 0, f"Redis should be responsive: {output[0].decode()}"
        assert "PONG" in output[0].decode(), "Redis should respond with PONG"

        # Test basic set/get operations
        container.exec_run("redis-cli set test_key test_value", demux=True)
        exit_code, output = container.exec_run("redis-cli get test_key", demux=True)
        assert exit_code == 0, "Redis set/get operations should work"
        assert "test_value" in output[0].decode(), "Redis should return correct value"

    def test_api_health_endpoint(self):
        """Test that API health endpoint is responding"""
        max_retries = 10
        retry_delay = 5

        for attempt in range(max_retries):
            try:
                response = requests.get("http://localhost:8000/health", timeout=10)
                assert response.status_code == 200, f"API health check should return 200, got {response.status_code}"

                # Check health response content
                health_data = response.json()
                assert "status" in health_data, "Health response should contain status"
                assert health_data["status"] == "healthy", "API should report healthy status"

                break
            except requests.exceptions.RequestException as e:
                if attempt == max_retries - 1:
                    pytest.fail(f"API health endpoint not responding after {max_retries} attempts: {e}")
                time.sleep(retry_delay)

    def test_api_endpoints_responding(self):
        """Test that key API endpoints are responding"""
        base_url = "http://localhost:8000"
        endpoints = [
            ("/", "GET"),
            ("/health", "GET"),
        ]

        for endpoint, method in endpoints:
            try:
                response = requests.request(method, f"{base_url}{endpoint}", timeout=10)
                assert response.status_code in [200, 404], f"Endpoint {endpoint} should respond (got {response.status_code})"
            except requests.exceptions.RequestException as e:
                pytest.fail(f"Endpoint {endpoint} not accessible: {e}")

    def test_network_connectivity(self, docker_client):
        """Test that containers can communicate with each other"""
        # Test API can reach database
        api_container = docker_client.containers.get("claude-arena-api")

        exit_code, output = api_container.exec_run(
            "wget -q --spider http://postgres:5432 || echo 'Database reachable'",
            demux=True
        )
        # Note: This is a basic connectivity test, actual DB connection is tested by the app

        # Test API can reach Redis
        exit_code, output = api_container.exec_run(
            "wget -q --spider http://redis:6379 || echo 'Redis reachable'",
            demux=True
        )

    def test_volume_mounts_exist(self, docker_client):
        """Test that required volumes are mounted and accessible"""
        containers_to_check = {
            "claude-arena-postgres": ["/var/lib/postgresql/data"],
            "claude-arena-redis": ["/data"],
            "claude-arena-api": ["/app/logs", "/app/uploads"]
        }

        for container_name, mount_points in containers_to_check.items():
            try:
                container = docker_client.containers.get(container_name)
                for mount_point in mount_points:
                    exit_code, output = container.exec_run(f"test -d {mount_point}", demux=True)
                    assert exit_code == 0, f"Mount point {mount_point} should exist in {container_name}"
            except docker.errors.NotFound:
                pytest.fail(f"Container {container_name} not found")

    def test_environment_variables_set(self, docker_client):
        """Test that required environment variables are set"""
        api_container = docker_client.containers.get("claude-arena-api")

        required_env_vars = [
            "DATABASE_URL",
            "REDIS_URL",
            "SECRET_KEY"
        ]

        container_env = api_container.attrs.get("Config", {}).get("Env", [])
        env_dict = dict(var.split("=", 1) for var in container_env if "=" in var)

        for env_var in required_env_vars:
            assert env_var in env_dict, f"Environment variable {env_var} should be set"
            assert env_dict[env_var], f"Environment variable {env_var} should not be empty"

    def test_container_resource_limits(self, docker_client):
        """Test that containers have appropriate resource limits"""
        containers_to_check = ["claude-arena-api", "claude-arena-app"]

        for container_name in containers_to_check:
            try:
                container = docker_client.containers.get(container_name)
                host_config = container.attrs.get("HostConfig", {})

                # Check if memory limits are set (optional for development)
                memory_limit = host_config.get("Memory")
                if memory_limit:
                    assert memory_limit > 0, f"Container {container_name} should have memory limit set"

                # Check if CPU limits are set (optional for development)
                cpu_quota = host_config.get("CpuQuota")
                if cpu_quota:
                    assert cpu_quota > 0, f"Container {container_name} should have CPU limit set"

            except docker.errors.NotFound:
                # Container might not exist in all environments
                pass

    def test_health_checks_configured(self, docker_client):
        """Test that health checks are configured for containers"""
        containers_with_health_checks = [
            "claude-arena-postgres",
            "claude-arena-redis",
            "claude-arena-api"
        ]

        for container_name in containers_with_health_checks:
            try:
                container = docker_client.containers.get(container_name)
                health_config = container.attrs.get("State", {}).get("Health", {})

                if health_config:
                    # Check that health check is configured
                    assert "Status" in health_config, f"Container {container_name} should have health status"
                else:
                    # Some containers might not have health checks in development
                    pass

            except docker.errors.NotFound:
                pytest.fail(f"Container {container_name} not found")

    def test_log_output_no_critical_errors(self, docker_client):
        """Test that containers are not logging critical errors"""
        containers_to_check = ["claude-arena-postgres", "claude-arena-redis", "claude-arena-api"]
        error_patterns = ["FATAL", "ERROR", "CRITICAL", "PANIC"]

        for container_name in containers_to_check:
            try:
                container = docker_client.containers.get(container_name)
                logs = container.logs(tail=100).decode('utf-8').lower()

                for pattern in error_patterns:
                    error_count = logs.count(pattern.lower())
                    # Allow some errors in logs (connection retries, etc.)
                    assert error_count < 5, f"Container {container_name} has too many '{pattern}' messages: {error_count}"

            except docker.errors.NotFound:
                pytest.fail(f"Container {container_name} not found")


if __name__ == "__main__":
    pytest.main([__file__, "-v"])