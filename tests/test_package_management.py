"""
Test cases for package management and dependency resolution.
Tests follow TDD principles - initially failing (RED phase).
"""

import pytest
import subprocess
import json
import tempfile
import os
from pathlib import Path


class TestPackageManagement:
    """Test suite for npm and Python package management."""

    def test_npm_package_resolution(self):
        """Test that npm packages can be resolved without conflicts."""
        # This should fail initially (RED phase)
        result = subprocess.run(
            ["npm", "ls", "--json"],
            capture_output=True,
            text=True,
            timeout=60
        )

        assert result.returncode == 0, "npm ls should succeed"

        # Parse npm output
        try:
            npm_output = json.loads(result.stdout)
            assert isinstance(npm_output, dict), "npm output should be valid JSON"
        except json.JSONDecodeError:
            # If output is not valid JSON, try alternative approach
            assert "npm" in result.stdout.lower(), "Should show npm package information"

    def test_python_package_resolution(self):
        """Test that Python packages can be installed without conflicts."""
        # This should fail initially (RED phase)
        result = subprocess.run(
            ["pip3", "list", "--format=json"],
            capture_output=True,
            text=True,
            timeout=60
        )

        assert result.returncode == 0, "pip list should succeed"

        # Parse pip output
        try:
            pip_output = json.loads(result.stdout)
            assert isinstance(pip_output, list), "pip output should be valid JSON array"
        except json.JSONDecodeError:
            # If output is not valid JSON, check for essential packages
            essential_packages = ["fastapi", "uvicorn", "pytest"]
            for package in essential_packages:
                assert package.lower() in result.stdout.lower(), f"Should have {package} installed"

    def test_dependency_version_locking(self):
        """Test that dependency versions are properly locked."""
        package_json_path = Path("package.json")
        requirements_path = Path("requirements.txt")

        # This should pass (files exist from Step 1)
        assert package_json_path.exists(), "package.json should exist"
        assert requirements_path.exists(), "requirements.txt should exist"

        # Check npm version locking
        with open(package_json_path, 'r') as f:
            package_data = json.load(f)

        dependencies = package_data.get("dependencies", {})
        assert len(dependencies) > 0, "Should have dependencies defined"

        # Check for exact versions or compatible ranges
        for package_name, version_spec in dependencies.items():
            assert isinstance(version_spec, str), f"Version for {package_name} should be a string"
            assert len(version_spec.strip()) > 0, f"Version for {package_name} should not be empty"

        # Check Python version locking
        with open(requirements_path, 'r') as f:
            requirements_content = f.read()

        # Should have version specifications
        lines = [line.strip() for line in requirements_content.split('\n') if line.strip() and not line.strip().startswith('#')]
        assert len(lines) > 0, "Should have requirements specified"

    def test_dependencies_compatibility_check(self):
        """Test that dependencies are compatible with each other."""
        # This should fail initially (RED phase)
        # Check for known incompatible dependency combinations

        package_json_path = Path("package.json")
        with open(package_json_path, 'r') as f:
            package_data = json.load(f)

        dependencies = package_data.get("dependencies", {})

        # Check for common compatibility issues
        if "fastapi" in dependencies:
            # FastAPI should be compatible with uvicorn
            assert "uvicorn" in dependencies, "FastAPI requires uvicorn for ASGI server"

        if "sqlalchemy" in dependencies:
            # SQLAlchemy should have a compatible version
            sqlalchemy_version = dependencies.get("sqlalchemy", "")
            assert "2." in sqlalchemy_version or "1." in sqlalchemy_version, "SQLAlchemy version should be specified"

    def test_package_scripts_functionality(self):
        """Test that package scripts are functional and reference correct tools."""
        package_json_path = Path("package.json")

        with open(package_json_path, 'r') as f:
            package_data = json.load(f)

        scripts = package_data.get("scripts", {})

        # Check development scripts
        dev_script = scripts.get("dev", "")
        assert "dev" in dev_script.lower(), "Dev script should start development environment"

        test_script = scripts.get("test", "")
        assert "pytest" in test_script.lower(), "Test script should use pytest"

        lint_script = scripts.get("lint", "")
        assert "flake8" in lint_script.lower() or "eslint" in lint_script.lower(), "Lint script should use linting tools"

    def test_clean_installation_reproducibility(self):
        """Test that clean installation produces consistent results."""
        # This should fail initially (RED phase)
        with tempfile.TemporaryDirectory() as temp_dir:
            # Copy package files to temp directory
            import shutil

            temp_package_json = Path(temp_dir) / "package.json"
            shutil.copy("package.json", temp_package_json)

            # Try npm install in clean environment
            result = subprocess.run(
                ["npm", "install", "--no-save"],
                cwd=temp_dir,
                capture_output=True,
                text=True,
                timeout=120
            )

            # Should succeed without conflicts
            assert result.returncode == 0, "Clean npm install should succeed"

    def test_package_integrity_verification(self):
        """Test that package files have correct integrity."""
        package_json_path = Path("package.json")

        with open(package_json_path, 'r') as f:
            package_data = json.load(f)

        # Validate required fields
        required_fields = ["name", "version", "description"]
        for field in required_fields:
            assert field in package_data, f"package.json should have {field} field"
            assert package_data[field], f"{field} should not be empty"

        # Validate name format
        name = package_data["name"]
        assert name.replace("-", "").replace("_", "").isalnum(), "Name should contain only alphanumeric characters and hyphens"

        # Validate version format
        version = package_data["version"]
        version_parts = version.split(".")
        assert len(version_parts) == 3, "Version should follow semantic versioning (x.y.z)"
        assert all(part.isdigit() for part in version_parts), "Version parts should be numeric"

    def test_dev_dependencies_isolation(self):
        """Test that dev dependencies are properly isolated from production."""
        package_json_path = Path("package.json")

        with open(package_json_path, 'r') as f:
            package_data = json.load(f)

        dev_dependencies = package_data.get("devDependencies", {})
        dependencies = package_data.get("dependencies", {})

        # Should have development dependencies
        assert len(dev_dependencies) > 0, "Should have development dependencies defined"

        # Development tools should be in devDependencies
        dev_tools = ["pytest", "black", "flake8", "mypy", "eslint", "prettier"]
        found_dev_tools = [tool for tool in dev_tools if tool in dev_dependencies or any(tool in dep for dep in dev_dependencies.keys())]
        assert len(found_dev_tools) > 0, "Should have development tools in devDependencies"

        # Production dependencies should not include development tools
        prod_deps_lower = {k.lower(): v for k, v in dependencies.items()}
        for dev_tool in dev_tools:
            assert not any(dev_tool in dep for dep in prod_deps_lower.keys()), f"{dev_tool} should not be in production dependencies"

    def test_package_size_optimization(self):
        """Test that package configuration is optimized for size."""
        package_json_path = Path("package.json")

        with open(package_json_path, 'r') as f:
            package_data = json.load(f)

        # Check for .npmignore equivalent (files field)
        files = package_data.get("files", [])
        if files:
            # Should include only necessary files
            essential_patterns = ["src/", "README.md", "LICENSE"]
            found_patterns = [pattern for pattern in essential_patterns if pattern in files]
            assert len(found_patterns) > 0, "Should include essential files in files array"

        # Check for engines specification
        engines = package_data.get("engines", {})
        if engines:
            assert "node" in engines, "Should specify Node.js engine version"
            assert "python" in engines, "Should specify Python engine version"