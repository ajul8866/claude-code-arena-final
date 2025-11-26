"""
Test cases for Claude Code Arena development environment setup.
Tests follow TDD principles - initially failing (RED phase).
"""

import pytest
import subprocess
import os
import json
from pathlib import Path


class TestDevelopmentEnvironment:
    """Test suite for development environment configuration and setup."""

    def test_package_json_exists_and_valid(self):
        """Test that package.json exists and contains required development scripts."""
        package_json_path = Path("package.json")

        # This should pass (already exists from Step 1)
        assert package_json_path.exists(), "package.json should exist"

        with open(package_json_path, 'r') as f:
            package_data = json.load(f)

        # Validate development scripts
        required_scripts = [
            "dev",
            "test",
            "build",
            "lint",
            "format",
            "setup"
        ]

        for script in required_scripts:
            assert script in package_data.get("scripts", {}), f"Script '{script}' should be defined"

    def test_requirements_txt_exists_and_valid(self):
        """Test that requirements.txt exists and contains essential dependencies."""
        requirements_path = Path("requirements.txt")

        # This should pass (already exists from Step 1)
        assert requirements_path.exists(), "requirements.txt should exist"

        with open(requirements_path, 'r') as f:
            requirements_content = f.read()

        # Check for essential development dependencies
        essential_deps = [
            "pytest",
            "black",
            "flake8",
            "mypy",
            "fastapi",
            "uvicorn"
        ]

        for dep in essential_deps:
            assert dep in requirements_content.lower(), f"Should include {dep} dependency"

    def test_dev_setup_script_exists(self):
        """Test that development setup script exists."""
        dev_setup_script = Path("scripts/dev-setup.sh")

        # This should fail initially (RED phase)
        assert dev_setup_script.exists(), "Development setup script should exist"
        assert dev_setup_script.is_file(), "dev-setup.sh should be a file"

        # Check script is executable
        assert os.access(dev_setup_script, os.X_OK), "dev-setup.sh should be executable"

    def test_monitor_js_script_exists(self):
        """Test that monitor.js script exists for development monitoring."""
        monitor_script = Path("scripts/monitor.js")

        # This should fail initially (RED phase)
        assert monitor_script.exists(), "Monitor script should exist"
        assert monitor_script.is_file(), "monitor.js should be a file"

        # Check script has JavaScript content
        with open(monitor_script, 'r') as f:
            content = f.read()
            assert len(content.strip()) > 0, "monitor.js should have content"
            assert "monitor" in content.lower(), "monitor.js should contain monitoring logic"

    def test_build_assets_script_exists(self):
        """Test that build-assets.js script exists for asset building."""
        build_script = Path("scripts/build-assets.js")

        # This should fail initially (RED phase)
        assert build_script.exists(), "Build assets script should exist"
        assert build_script.is_file(), "build-assets.js should be a file"

        # Check script has build logic
        with open(build_script, 'r') as f:
            content = f.read()
            assert len(content.strip()) > 0, "build-assets.js should have content"
            assert "build" in content.lower(), "build-assets.js should contain build logic"

    def test_vscode_configuration_exists(self):
        """Test that VS Code development configuration exists."""
        vscode_dir = Path(".vscode")
        settings_file = vscode_dir / "settings.json"

        # This should fail initially (RED phase)
        assert vscode_dir.exists(), ".vscode directory should exist"
        assert settings_file.exists(), "VS Code settings.json should exist"

        with open(settings_file, 'r') as f:
            settings_data = json.load(f)

        # Check for essential VS Code settings
        essential_settings = [
            "python.defaultInterpreterPath",
            "editor.formatOnSave"
        ]

        for setting in essential_settings:
            assert setting in settings_data, f"VS Code should have {setting} configured"

    def test_pytest_configuration_exists(self):
        """Test that pytest configuration file exists."""
        pytest_config = Path("pytest.ini")

        # This should fail initially (RED phase)
        assert pytest_config.exists(), "pytest.ini should exist"

        with open(pytest_config, 'r') as f:
            config_content = f.read()

        # Check for essential pytest configuration
        assert "[tool:pytest]" in config_content, "Should have pytest tool configuration"
        assert "testpaths" in config_content.lower(), "Should specify test paths"

    def test_docker_development_config_exists(self):
        """Test that Docker development configuration exists."""
        docker_compose = Path("docker-compose.yml")
        dockerfile_dev = Path("Dockerfile.dev")

        # This should fail initially (RED phase)
        assert docker_compose.exists(), "docker-compose.yml should exist"
        assert dockerfile_dev.exists(), "Dockerfile.dev should exist"

        # Check docker-compose has development services
        with open(docker_compose, 'r') as f:
            compose_content = f.read()
            assert "services:" in compose_content, "Should define services"
            assert "development" in compose_content.lower(), "Should include development configuration"

    def test_environment_validation_script_exists(self):
        """Test that environment validation script exists."""
        validate_script = Path("scripts/validate-env.sh")

        # This should fail initially (RED phase)
        assert validate_script.exists(), "Environment validation script should exist"
        assert os.access(validate_script, os.X_OK), "validate-env.sh should be executable"

        # Check script validates environment
        with open(validate_script, 'r') as f:
            content = f.read()
            assert "validate" in content.lower(), "Should contain validation logic"
            assert "environment" in content.lower(), "Should validate environment"

    def test_logging_configuration_exists(self):
        """Test that logging configuration exists."""
        logging_config = Path("src/config/logging.py")

        # This should fail initially (RED phase)
        assert logging_config.exists(), "Logging configuration should exist"

        with open(logging_config, 'r') as f:
            config_content = f.read()

        # Check for logging configuration elements
        assert "logging" in config_content.lower(), "Should contain logging configuration"
        assert "format" in config_content.lower(), "Should define log format"

    def test_database_configuration_exists(self):
        """Test that database configuration exists."""
        db_config = Path("src/config/database.py")

        # This should fail initially (RED phase)
        assert db_config.exists(), "Database configuration should exist"

        with open(db_config, 'r') as f:
            config_content = f.read()

        # Check for database configuration elements
        assert "database" in config_content.lower(), "Should contain database configuration"
        assert "url" in config_content.lower(), "Should define database URL"

    def test_main_application_entry_point(self):
        """Test that main application entry point exists."""
        main_app = Path("src/main.py")

        # This should fail initially (RED phase)
        assert main_app.exists(), "Main application entry point should exist"

        with open(main_app, 'r') as f:
            app_content = f.read()

        # Check for FastAPI application
        assert "fastapi" in app_content.lower(), "Should import FastAPI"
        assert "app" in app_content, "Should define app variable"

    def test_development_server_startup_script(self):
        """Test that development server startup script exists."""
        start_script = Path("scripts/start-dev.sh")

        # This should fail initially (RED phase)
        assert start_script.exists(), "Development server startup script should exist"
        assert os.access(start_script, os.X_OK), "start-dev.sh should be executable"

        # Check script starts development server
        with open(start_script, 'r') as f:
            content = f.read()
            assert "uvicorn" in content.lower(), "Should start uvicorn server"
            assert "dev" in content.lower(), "Should use development mode"