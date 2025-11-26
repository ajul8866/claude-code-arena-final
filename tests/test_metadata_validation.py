"""
Test cases for Claude Code Arena plugin metadata validation.
Tests follow TDD principles - initially failing (RED phase).
"""

import pytest
import json
import jsonschema
from pathlib import Path


class TestPluginMetadataValidation:
    """Test suite for plugin.json metadata validation."""

    def test_plugin_json_schema_compliance(self):
        """Test that plugin.json complies with Claude Code CLI plugin schema."""
        plugin_json_path = Path(".claude-plugin/plugin.json")

        # This should fail initially (RED phase)
        assert plugin_json_path.exists(), "plugin.json should exist"

        with open(plugin_json_path, 'r') as f:
            plugin_data = json.load(f)

        # Define Claude Code CLI plugin schema
        schema = {
            "type": "object",
            "required": ["name", "version", "description", "author", "commands"],
            "properties": {
                "name": {
                    "type": "string",
                    "pattern": "^[a-z0-9-]+$",
                    "minLength": 1,
                    "maxLength": 100
                },
                "version": {
                    "type": "string",
                    "pattern": "^\\d+\\.\\d+\\.\\d+$"  # Semantic versioning
                },
                "description": {
                    "type": "string",
                    "minLength": 10,
                    "maxLength": 500
                },
                "author": {
                    "type": "string",
                    "minLength": 1,
                    "maxLength": 100
                },
                "homepage": {
                    "type": "string",
                    "format": "uri"
                },
                "repository": {
                    "type": "object",
                    "properties": {
                        "type": {"type": "string"},
                        "url": {"type": "string", "format": "uri"}
                    }
                },
                "keywords": {
                    "type": "array",
                    "items": {"type": "string"}
                },
                "license": {
                    "type": "string"
                },
                "engines": {
                    "type": "object",
                    "properties": {
                        "claude-code": {"type": "string"}
                    }
                },
                "commands": {
                    "type": "array",
                    "items": {
                        "type": "object",
                        "required": ["name", "description"],
                        "properties": {
                            "name": {"type": "string"},
                            "description": {"type": "string"},
                            "category": {"type": "string"}
                        }
                    }
                }
            }
        }

        # Validate JSON against schema (should fail in RED phase)
        jsonschema.validate(instance=plugin_data, schema=schema)

    def test_plugin_name_validation(self):
        """Test plugin name meets requirements."""
        plugin_json_path = Path(".claude-plugin/plugin.json")

        with open(plugin_json_path, 'r') as f:
            plugin_data = json.load(f)

        name = plugin_data["name"]

        # Validate name format
        assert name == "claude-code-arena", f"Plugin name should be 'claude-code-arena', got '{name}'"
        assert "-" in name, "Plugin name should use hyphens instead of spaces"
        assert not any(char.isupper() for char in name), "Plugin name should be lowercase"
        assert name.replace("-", "").isalnum(), "Plugin name should contain only alphanumeric characters and hyphens"

    def test_plugin_version_format(self):
        """Test plugin version follows semantic versioning."""
        plugin_json_path = Path(".claude-plugin/plugin.json")

        with open(plugin_json_path, 'r') as f:
            plugin_data = json.load(f)

        version = plugin_data["version"]

        # Validate semantic versioning format
        import re
        version_pattern = r'^\d+\.\d+\.\d+$'
        assert re.match(version_pattern, version), f"Version '{version}' should follow semantic versioning (x.y.z)"

        # Parse version components
        major, minor, patch = map(int, version.split('.'))
        assert major >= 0, "Major version should be non-negative"
        assert minor >= 0, "Minor version should be non-negative"
        assert patch >= 0, "Patch version should be non-negative"

    def test_plugin_description_quality(self):
        """Test plugin description meets quality standards."""
        plugin_json_path = Path(".claude-plugin/plugin.json")

        with open(plugin_json_path, 'r') as f:
            plugin_data = json.load(f)

        description = plugin_data["description"]

        # Quality checks
        assert len(description) >= 50, "Description should be at least 50 characters"
        assert len(description) <= 500, "Description should not exceed 500 characters"
        assert "arena" in description.lower(), "Description should mention 'arena'"
        assert "competition" in description.lower() or "coding" in description.lower(), "Description should mention competition or coding"

    def test_plugin_commands_structure(self):
        """Test plugin commands are properly structured."""
        plugin_json_path = Path(".claude-plugin/plugin.json")

        with open(plugin_json_path, 'r') as f:
            plugin_data = json.load(f)

        commands = plugin_data["commands"]

        # Validate commands structure
        assert isinstance(commands, list), "Commands should be a list"
        assert len(commands) > 0, "Should have at least one command defined"

        # Check for expected arena commands
        expected_commands = ["arena", "arena-create", "arena-join", "arena-status", "arena-help"]
        command_names = [cmd["name"] for cmd in commands]

        for expected_cmd in expected_commands:
            assert expected_cmd in command_names, f"Command '{expected_cmd}' should be defined"

        # Validate each command structure
        for command in commands:
            assert "name" in command, "Each command should have a name"
            assert "description" in command, "Each command should have a description"
            assert isinstance(command["name"], str), "Command name should be a string"
            assert isinstance(command["description"], str), "Command description should be a string"
            assert len(command["description"]) >= 10, "Command description should be meaningful"

    def test_plugin_author_and_license(self):
        """Test plugin author and license information."""
        plugin_json_path = Path(".claude-plugin/plugin.json")

        with open(plugin_json_path, 'r') as f:
            plugin_data = json.load(f)

        # Validate author
        author = plugin_data["author"]
        assert isinstance(author, str), "Author should be a string"
        assert len(author.strip()) > 0, "Author should not be empty"
        assert len(author) <= 100, "Author name should not exceed 100 characters"

        # Check if license exists (optional but recommended)
        if "license" in plugin_data:
            license_name = plugin_data["license"]
            assert isinstance(license_name, str), "License should be a string"
            valid_licenses = ["MIT", "Apache-2.0", "GPL-3.0", "BSD-3-Clause", "ISC"]
            assert license_name in valid_licenses, f"License '{license_name}' should be a standard license"

    def test_plugin_homepage_and_repository(self):
        """Test optional homepage and repository fields."""
        plugin_json_path = Path(".claude-plugin/plugin.json")

        with open(plugin_json_path, 'r') as f:
            plugin_data = json.load(f)

        # Homepage validation (optional)
        if "homepage" in plugin_data and plugin_data["homepage"]:
            import re
            url_pattern = r'^https?:\/\/.+\..+'
            assert re.match(url_pattern, plugin_data["homepage"]), "Homepage should be a valid URL"

        # Repository validation (optional)
        if "repository" in plugin_data and plugin_data["repository"]:
            repository = plugin_data["repository"]
            assert isinstance(repository, dict), "Repository should be an object"
            if "url" in repository:
                import re
                url_pattern = r'^https?:\/\/.+\..+'
                assert re.match(url_pattern, repository["url"]), "Repository URL should be valid"

    def test_plugin_keywords_quality(self):
        """Test plugin keywords are relevant and well-chosen."""
        plugin_json_path = Path(".claude-plugin/plugin.json")

        with open(plugin_json_path, 'r') as f:
            plugin_data = json.load(f)

        # Keywords validation (optional)
        if "keywords" in plugin_data:
            keywords = plugin_data["keywords"]

            assert isinstance(keywords, list), "Keywords should be a list"
            assert len(keywords) <= 10, "Should not have more than 10 keywords"

            # Check for relevant keywords
            relevant_keywords = ["arena", "competition", "coding", "ai", "claude", "code"]
            keyword_text = " ".join(keywords).lower()
            assert any(kw in keyword_text for kw in relevant_keywords), "Keywords should include relevant terms"

            # Validate individual keywords
            for keyword in keywords:
                assert isinstance(keyword, str), "Each keyword should be a string"
                assert len(keyword.strip()) > 0, "Keywords should not be empty"
                assert len(keyword) <= 50, "Individual keywords should not exceed 50 characters"
                assert " " not in keyword, "Keywords should not contain spaces"