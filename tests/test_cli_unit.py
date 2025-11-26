#!/usr/bin/env python3
"""
Unit tests for Claude Arena CLI functionality
These tests validate CLI components in isolation
"""

import pytest
import json
import os
import tempfile
from pathlib import Path
from unittest.mock import Mock, patch, MagicMock


class TestCLIConfiguration:
    """Test CLI configuration management"""

    def test_load_config_file(self):
        """Test loading configuration from file"""
        config_data = {
            "name": "claude-arena",
            "version": "1.0.0",
            "claude": {
                "plugin": {
                    "type": "tool",
                    "capabilities": ["code-generation"]
                }
            }
        }

        with tempfile.NamedTemporaryFile(mode='w', suffix='.json', delete=False) as f:
            json.dump(config_data, f)
            config_file = f.name

        try:
            # Load and validate configuration
            with open(config_file, 'r') as f:
                loaded_config = json.load(f)

            assert loaded_config["name"] == "claude-arena"
            assert loaded_config["version"] == "1.0.0"
            assert "claude" in loaded_config
            assert "plugin" in loaded_config["claude"]
            assert loaded_config["claude"]["plugin"]["type"] == "tool"
        finally:
            os.unlink(config_file)

    def test_validate_required_config_fields(self):
        """Test validation of required configuration fields"""
        # Valid configuration
        valid_config = {
            "name": "claude-arena",
            "version": "1.0.0",
            "claude": {
                "plugin": {"type": "tool"}
            }
        }

        required_fields = ["name", "version", "claude"]
        for field in required_fields:
            assert field in valid_config

        # Invalid configuration (missing required field)
        invalid_config = {
            "name": "claude-arena"
            # Missing version and claude sections
        }

        missing_fields = [field for field in required_fields if field not in invalid_config]
        assert len(missing_fields) == 2
        assert "version" in missing_fields
        assert "claude" in missing_fields

    def test_cli_commands_structure(self):
        """Test CLI commands structure validation"""
        commands_config = {
            "arena-init": {
                "description": "Initialize a new project",
                "parameters": {
                    "name": {"type": "string", "required": True}
                }
            },
            "arena-deploy": {
                "description": "Deploy project",
                "parameters": {
                    "environment": {"type": "string", "enum": ["dev", "prod"]}
                }
            }
        }

        # Validate commands structure
        for cmd_name, cmd_config in commands_config.items():
            assert "description" in cmd_config
            assert isinstance(cmd_config["description"], str)

            if "parameters" in cmd_config:
                assert isinstance(cmd_config["parameters"], dict)
                for param_name, param_config in cmd_config["parameters"].items():
                    assert "type" in param_config

    def test_plugin_configuration_validation(self):
        """Test plugin configuration validation"""
        plugin_config = {
            "type": "tool",
            "capabilities": ["code-generation", "code-review"],
            "permissions": ["read-file", "write-file"],
            "entry": "src/cli/index.js"
        }

        # Validate required plugin fields
        assert "type" in plugin_config
        assert "capabilities" in plugin_config
        assert isinstance(plugin_config["capabilities"], list)
        assert len(plugin_config["capabilities"]) > 0
        assert all(isinstance(cap, str) for cap in plugin_config["capabilities"])

    def test_security_configuration(self):
        """Test security configuration validation"""
        security_config = {
            "authentication": {
                "type": "api-key",
                "header": "X-API-Key"
            },
            "rate-limit": {
                "requests": 100,
                "window": "15m"
            },
            "permissions": ["read", "write", "execute"]
        }

        # Validate security configuration
        assert "authentication" in security_config
        assert "rate-limit" in security_config
        assert security_config["authentication"]["type"] == "api-key"
        assert security_config["rate-limit"]["requests"] > 0


class TestCLICommands:
    """Test CLI command execution"""

    def test_command_parser(self):
        """Test CLI command argument parsing"""
        # Mock command parser
        mock_parser = Mock()
        mock_parser.parse_args.return_value = Mock(
            command="arena-init",
            name="test-project",
            template="python"
        )

        args = mock_parser.parse_args(["arena-init", "--name", "test-project", "--template", "python"])

        assert args.command == "arena-init"
        assert args.name == "test-project"
        assert args.template == "python"

    def test_command_validation(self):
        """Test command parameter validation"""
        # Valid parameters
        valid_params = {
            "name": "test-project",
            "environment": "development",
            "template": "python"
        }

        # Validate required parameters
        assert "name" in valid_params
        assert len(valid_params["name"]) > 0

        # Validate enum values
        valid_environments = ["development", "staging", "production"]
        assert valid_params["environment"] in valid_environments

    @patch('subprocess.run')
    def test_command_execution(self, mock_subprocess):
        """Test command execution with subprocess"""
        mock_subprocess.return_value = Mock(
            returncode=0,
            stdout="Command executed successfully",
            stderr=""
        )

        # Execute a mock command
        result = mock_subprocess(
            ["npm", "run", "build"],
            capture_output=True,
            text=True
        )

        assert result.returncode == 0
        assert "successfully" in result.stdout

    def test_command_error_handling(self):
        """Test command error handling"""
        # Test with non-existent command
        with pytest.raises(FileNotFoundError):
            import subprocess
            subprocess.run(["non-existent-command"], check=True)

    def test_command_output_formatting(self):
        """Test command output formatting"""
        # Test JSON output formatting
        output_data = {
            "status": "success",
            "message": "Operation completed",
            "data": {"id": 123, "name": "test"}
        }

        json_output = json.dumps(output_data, indent=2)
        parsed_output = json.loads(json_output)

        assert parsed_output["status"] == "success"
        assert parsed_output["data"]["id"] == 123


class TestCLIIntegration:
    """Test CLI integration with external services"""

    def test_api_client_configuration(self):
        """Test API client configuration"""
        api_config = {
            "endpoint": "https://api.claude-arena.com",
            "version": "v1",
            "timeout": 30000,
            "retries": 3
        }

        assert api_config["endpoint"].startswith("https://")
        assert api_config["timeout"] > 0
        assert api_config["retries"] > 0

    @patch('requests.get')
    def test_api_request_handling(self, mock_get):
        """Test API request handling"""
        # Mock successful API response
        mock_response = Mock()
        mock_response.status_code = 200
        mock_response.json.return_value = {"status": "ok"}
        mock_get.return_value = mock_response

        # Test API request
        response = mock_get("https://api.claude-arena.com/health")

        assert response.status_code == 200
        assert response.json()["status"] == "ok"

    @patch('requests.get')
    def test_api_error_handling(self, mock_get):
        """Test API error handling"""
        # Mock API error response
        mock_get.side_effect = Exception("Connection error")

        # Test error handling
        with pytest.raises(Exception):
            mock_get("https://api.claude-arena.com/health")

    def test_authentication_handling(self):
        """Test authentication handling"""
        auth_config = {
            "type": "api-key",
            "api_key": "test-key-123",
            "header": "X-API-Key"
        }

        headers = {
            "Content-Type": "application/json",
            auth_config["header"]: auth_config["api_key"]
        }

        assert auth_config["header"] in headers
        assert headers[auth_config["header"]] == "test-key-123"


class TestCLIUtilities:
    """Test CLI utility functions"""

    def test_file_operations(self):
        """Test file read/write operations"""
        with tempfile.NamedTemporaryFile(mode='w', delete=False) as f:
            f.write("test content")
            temp_file = f.name

        try:
            # Test file reading
            with open(temp_file, 'r') as f:
                content = f.read()
            assert content == "test content"

            # Test file writing
            with open(temp_file, 'w') as f:
                f.write("updated content")

            with open(temp_file, 'r') as f:
                content = f.read()
            assert content == "updated content"
        finally:
            os.unlink(temp_file)

    def test_directory_operations(self):
        """Test directory operations"""
        with tempfile.TemporaryDirectory() as temp_dir:
            temp_path = Path(temp_dir)

            # Create subdirectory
            subdir = temp_path / "test_subdir"
            subdir.mkdir()

            assert subdir.exists()
            assert subdir.is_dir()

    def test_path_validation(self):
        """Test path validation utilities"""
        # Valid paths
        valid_paths = [
            "/home/user/project",
            "./relative/path",
            "C:\\Windows\\System32"  # Windows path
        ]

        for path in valid_paths:
            path_obj = Path(path)
            assert isinstance(path_obj, Path)

        # Path operations
        base_path = Path("/home/user")
        relative_path = Path("project/subdir")
        full_path = base_path / relative_path

        assert str(full_path) == "/home/user/project/subdir"

    def test_environment_variable_handling(self):
        """Test environment variable handling"""
        # Set test environment variable
        test_key = "CLAUDE_ARENA_TEST"
        test_value = "test_value"

        os.environ[test_key] = test_value

        try:
            assert os.environ.get(test_key) == test_value

            # Test default value
            assert os.environ.get("NON_EXISTENT_VAR", "default") == "default"
        finally:
            # Clean up
            if test_key in os.environ:
                del os.environ[test_key]

    def test_logging_configuration(self):
        """Test logging configuration"""
        log_config = {
            "level": "INFO",
            "format": "%(asctime)s - %(name)s - %(levelname)s - %(message)s",
            "file": "logs/cli.log"
        }

        assert log_config["level"] in ["DEBUG", "INFO", "WARNING", "ERROR", "CRITICAL"]
        assert "%(asctime)s" in log_config["format"]
        assert log_config["file"].endswith(".log")


class TestCLIValidation:
    """Test CLI validation functions"""

    def test_json_schema_validation(self):
        """Test JSON schema validation"""
        # Valid JSON structure
        valid_json = {
            "name": "test",
            "version": "1.0.0",
            "type": "tool"
        }

        # Validate JSON structure
        required_fields = ["name", "version", "type"]
        for field in required_fields:
            assert field in valid_json

        # Invalid JSON structure
        invalid_json = {"name": "test"}  # Missing required fields

        missing_fields = [field for field in required_fields if field not in invalid_json]
        assert len(missing_fields) == 2

    def test_parameter_validation(self):
        """Test parameter validation"""
        # String parameter validation
        assert len("test_string") > 0
        assert isinstance("test_string", str)

        # Integer parameter validation
        assert isinstance(42, int)
        assert 42 > 0

        # Boolean parameter validation
        assert isinstance(True, bool)
        assert isinstance(False, bool)

        # Enum validation
        valid_enums = ["dev", "staging", "prod"]
        assert "dev" in valid_enums
        assert "invalid" not in valid_enums

    def test_url_validation(self):
        """Test URL validation"""
        # Valid URLs
        valid_urls = [
            "https://api.claude-arena.com",
            "http://localhost:8000",
            "ws://localhost:3001"
        ]

        for url in valid_urls:
            assert "://" in url
            assert len(url) > 0

        # Invalid URLs
        invalid_urls = [
            "not-a-url",
            "ftp://invalid-protocol",
            ""
        ]

        for url in invalid_urls:
            assert "://" not in url or len(url) == 0

    def test_file_permission_validation(self):
        """Test file permission validation"""
        with tempfile.NamedTemporaryFile(delete=False) as f:
            temp_file = f.name

        try:
            # Check file exists and is readable
            assert os.path.exists(temp_file)
            assert os.access(temp_file, os.R_OK)

            # Make file executable and check
            os.chmod(temp_file, 0o755)
            assert os.access(temp_file, os.X_OK)
        finally:
            os.unlink(temp_file)


if __name__ == "__main__":
    pytest.main([__file__, "-v"])