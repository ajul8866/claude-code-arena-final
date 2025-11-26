"""
Test cases for Claude Code Arena plugin structure validation.
Tests follow TDD principles - initially failing (RED phase).
"""

import pytest
import os
import json
from pathlib import Path


class TestPluginStructure:
    """Test suite for plugin directory structure creation and validation."""

    def test_plugin_directory_exists(self):
        """Test that .claude-plugin directory exists with proper structure."""
        plugin_dir = Path(".claude-plugin")

        # This should fail initially (RED phase)
        assert plugin_dir.exists(), ".claude-plugin directory should exist"
        assert plugin_dir.is_dir(), ".claude-plugin should be a directory"

        # Check for required subdirectories
        required_dirs = ["commands"]
        for dir_name in required_dirs:
            dir_path = Path(f".claude/{dir_name}")
            assert dir_path.exists(), f".claude/{dir_name} directory should exist"
            assert dir_path.is_dir(), f".claude/{dir_name} should be a directory"

    def test_plugin_json_exists(self):
        """Test that plugin.json file exists with required structure."""
        plugin_json_path = Path(".claude-plugin/plugin.json")

        # This should fail initially (RED phase)
        assert plugin_json_path.exists(), "plugin.json should exist in .claude-plugin directory"
        assert plugin_json_path.is_file(), "plugin.json should be a file"

        # Validate JSON structure
        with open(plugin_json_path, 'r') as f:
            plugin_data = json.load(f)

        # Required fields according to Claude Code CLI plugin spec
        required_fields = ["name", "version", "description", "author", "commands"]
        for field in required_fields:
            assert field in plugin_data, f"plugin.json should contain '{field}' field"

        # Validate data types
        assert isinstance(plugin_data["name"], str), "Plugin name should be a string"
        assert isinstance(plugin_data["version"], str), "Plugin version should be a string"
        assert isinstance(plugin_data["description"], str), "Plugin description should be a string"
        assert isinstance(plugin_data["author"], str), "Plugin author should be a string"
        assert isinstance(plugin_data["commands"], list), "Plugin commands should be a list"

    def test_command_files_exist(self):
        """Test that basic arena command files exist."""
        command_files = [
            ".claude/commands/arena.md",
            ".claude/commands/arena-create.md",
            ".claude/commands/arena-join.md",
            ".claude/commands/arena-status.md",
            ".claude/commands/arena-help.md"
        ]

        for file_path in command_files:
            path = Path(file_path)
            # This should fail initially (RED phase)
            assert path.exists(), f"Command file {file_path} should exist"
            assert path.is_file(), f"{file_path} should be a file"

            # Validate file has content
            with open(path, 'r') as f:
                content = f.read()
                assert len(content.strip()) > 0, f"{file_path} should not be empty"
                assert "description:" in content.lower(), f"{file_path} should contain description"

    def test_readme_exists(self):
        """Test that README.md exists with proper content."""
        readme_path = Path("README.md")

        # This should fail initially (RED phase)
        assert readme_path.exists(), "README.md should exist"
        assert readme_path.is_file(), "README.md should be a file"

        with open(readme_path, 'r') as f:
            content = f.read()

        # Check for essential sections
        required_sections = ["installation", "usage", "commands"]
        for section in required_sections:
            assert section in content.lower(), f"README should contain {section} section"

        assert len(content.strip()) > 100, "README should have substantial content"

    def test_package_json_exists(self):
        """Test that package.json exists with required dependencies."""
        package_json_path = Path("package.json")

        # This should fail initially (RED phase)
        assert package_json_path.exists(), "package.json should exist"
        assert package_json_path.is_file(), "package.json should be a file"

        with open(package_json_path, 'r') as f:
            package_data = json.load(f)

        # Required fields
        required_fields = ["name", "version", "description", "dependencies"]
        for field in required_fields:
            assert field in package_data, f"package.json should contain '{field}' field"

        # Check for essential dependencies
        essential_deps = ["fastapi", "uvicorn", "pydantic"]
        for dep in essential_deps:
            assert dep in package_data["dependencies"], f"Should include {dep} dependency"

    def test_python_requirements_exist(self):
        """Test that requirements.txt exists with essential packages."""
        requirements_path = Path("requirements.txt")

        # This should fail initially (RED phase)
        assert requirements_path.exists(), "requirements.txt should exist"
        assert requirements_path.is_file(), "requirements.txt should be a file"

        with open(requirements_path, 'r') as f:
            requirements = f.read()

        # Check for essential Python packages
        essential_packages = ["fastapi", "uvicorn", "pydantic", "sqlalchemy"]
        for package in essential_packages:
            assert package in requirements.lower(), f"requirements.txt should include {package}"


class TestPluginPermissions:
    """Test suite for plugin file and directory permissions."""

    def test_directory_permissions(self):
        """Test that directories have proper permissions."""
        directories = [".claude-plugin", ".claude", ".claude/commands", "tests"]

        for dir_path in directories:
            path = Path(dir_path)
            if path.exists():
                stat_info = path.stat()
                # Directory should be readable and executable
                assert stat_info.st_mode & 0o555 != 0, f"{dir_path} should be readable and executable"

    def test_file_permissions(self):
        """Test that files have proper permissions."""
        files = [
            ".claude-plugin/plugin.json",
            "README.md",
            "package.json"
        ]

        for file_path in files:
            path = Path(file_path)
            if path.exists():
                stat_info = path.stat()
                # Files should be readable
                assert stat_info.st_mode & 0o444 != 0, f"{file_path} should be readable"