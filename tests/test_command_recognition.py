"""
Test cases for Claude Code Arena command recognition and functionality.
Tests follow TDD principles - initially failing (RED phase).
"""

import pytest
import subprocess
import os
from pathlib import Path


class TestCommandRecognition:
    """Test suite for command discovery and recognition by Claude Code CLI."""

    def test_command_files_are_readable(self):
        """Test that all command files exist and are readable."""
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

            # Check file is readable
            assert os.access(path, os.R_OK), f"{file_path} should be readable"

            # Check file has substantial content
            with open(path, 'r') as f:
                content = f.read()
                assert len(content.strip()) > 50, f"{file_path} should have substantial content"

    def test_arena_command_structure(self):
        """Test that main arena command has proper structure."""
        arena_command_path = Path(".claude/commands/arena.md")

        with open(arena_command_path, 'r') as f:
            content = f.read()

        # Check for required frontmatter elements
        required_frontmatter = ["description:", "argument-hint:", "examples:"]
        for element in required_frontmatter:
            assert element in content, f"arena.md should contain {element} in frontmatter"

        # Check that it references other commands
        assert "arena-create" in content or "create" in content.lower(), "arena.md should reference create command"
        assert "arena-join" in content or "join" in content.lower(), "arena.md should reference join command"
        assert "arena-status" in content or "status" in content.lower(), "arena.md should reference status command"

        # Check for help content
        assert "help" in content.lower(), "arena.md should provide help information"

    def test_arena_create_command_structure(self):
        """Test that arena-create command has proper structure and validation."""
        create_command_path = Path(".claude/commands/arena-create.md")

        with open(create_command_path, 'r') as f:
            content = f.read()

        # Check for required elements
        required_elements = ["description:", "argument-hint:", "examples:"]
        for element in required_elements:
            assert element in content, f"arena-create.md should contain {element}"

        # Check for competition type validation
        assert "competition-type" in content or "type" in content.lower(), "Should validate competition type"
        assert "language" in content.lower(), "Should validate programming language"
        assert "repository" in content.lower() or "repo" in content.lower(), "Should validate repository URL"

        # Check for error handling
        assert "error" in content.lower() or "invalid" in content.lower(), "Should include error handling"

        # Check for example usage
        assert "head-to-head" in content.lower(), "Should include head-to-head example"
        assert "python" in content.lower() or "javascript" in content.lower(), "Should include language example"

    def test_arena_join_command_structure(self):
        """Test that arena-join command has proper structure."""
        join_command_path = Path(".claude/commands/arena-join.md")

        with open(join_command_path, 'r') as f:
            content = f.read()

        # Check for required elements
        required_elements = ["description:", "argument-hint:", "examples:"]
        for element in required_elements:
            assert element in content, f"arena-join.md should contain {element}"

        # Check for room ID validation
        assert "room-id" in content or "room" in content.lower(), "Should validate room ID"
        assert "agent" in content.lower(), "Should handle agent name or ID"

        # Check for success message
        assert "success" in content.lower() or "joined" in content.lower(), "Should indicate successful join"

    def test_arena_status_command_structure(self):
        """Test that arena-status command has proper structure."""
        status_command_path = Path(".claude/commands/arena-status.md")

        with open(status_command_path, 'r') as f:
            content = f.read()

        # Check for required elements
        required_elements = ["description:", "argument-hint:", "examples:"]
        for element in required_elements:
            assert element in content, f"arena-status.md should contain {element}"

        # Check for status information
        assert "status" in content.lower(), "Should display competition status"
        assert "participants" in content.lower() or "players" in content.lower(), "Should show participants"
        assert "time" in content.lower(), "Should show time information"

    def test_arena_help_command_structure(self):
        """Test that arena-help command provides comprehensive help."""
        help_command_path = Path(".claude/commands/arena-help.md")

        with open(help_command_path, 'r') as f:
            content = f.read()

        # Check for help content structure
        assert "commands" in content.lower(), "Should list available commands"
        assert "usage" in content.lower(), "Should provide usage information"
        assert "examples" in content.lower(), "Should include examples"

        # Check that it references other commands
        commands_mentioned = ["create", "join", "status", "help"]
        content_lower = content.lower()
        mentioned_count = sum(1 for cmd in commands_mentioned if cmd in content_lower)
        assert mentioned_count >= 3, f"Should mention at least 3 commands, found {mentioned_count}"

    def test_command_frontmatter_validation(self):
        """Test that all command files have valid YAML frontmatter."""
        command_files = [
            ".claude/commands/arena.md",
            ".claude/commands/arena-create.md",
            ".claude/commands/arena-join.md",
            ".claude/commands/arena-status.md",
            ".claude/commands/arena-help.md"
        ]

        for file_path in command_files:
            path = Path(file_path)
            with open(path, 'r') as f:
                content = f.read()

            # Check for YAML frontmatter markers
            assert content.startswith("---"), f"{file_path} should start with YAML frontmatter"
            assert "---" in content[4:], f"{file_path} should have closing frontmatter marker"

            # Extract frontmatter and validate basic structure
            frontmatter_end = content.find("---", 4)
            if frontmatter_end != -1:
                frontmatter = content[4:frontmatter_end]

                # Check for required frontmatter fields
                assert "description:" in frontmatter, f"{file_path} should have description in frontmatter"

                # Validate description content
                description_line = [line for line in frontmatter.split('\n') if 'description:' in line][0]
                description = description_line.split('description:', 1)[1].strip()
                assert len(description) > 10, f"{file_path} description should be meaningful"
                assert description.endswith('"') or description.endswith("'"), f"{file_path} description should be quoted"

    def test_command_examples_quality(self):
        """Test that command examples are clear and realistic."""
        command_files = [
            ".claude/commands/arena-create.md",
            ".claude/commands/arena-join.md",
            ".claude/commands/arena-status.md"
        ]

        for file_path in command_files:
            path = Path(file_path)
            with open(path, 'r') as f:
                content = f.read()

            # Check for examples section
            assert "examples:" in content, f"{file_path} should have examples section"

            # Extract and validate examples
            examples_start = content.find("examples:")
            if examples_start != -1:
                examples_section = content[examples_start:]

                # Check for command format
                assert "/arena" in examples_section, f"{file_path} should show proper command format"

                # Check for realistic values
                if "create" in file_path:
                    assert "python" in examples_section.lower() or "javascript" in examples_section.lower(), f"{file_path} should include realistic language examples"
                    assert "github.com" in examples_section or "gitlab.com" in examples_section, f"{file_path} should include realistic repository URLs"

    def test_command_error_handling(self):
        """Test that commands include proper error handling."""
        command_files = [
            ".claude/commands/arena-create.md",
            ".claude/commands/arena-join.md",
            ".claude/commands/arena-status.md"
        ]

        for file_path in command_files:
            path = Path(file_path)
            with open(path, 'r') as f:
                content = f.read()

            # Check for error handling patterns
            error_patterns = ["error", "invalid", "failed", "required", "missing"]
            content_lower = content.lower()

            found_errors = sum(1 for pattern in error_patterns if pattern in content_lower)
            assert found_errors >= 1, f"{file_path} should include error handling messages"

    def test_command_tool_permissions(self):
        """Test that commands specify allowed tools properly."""
        command_files = [
            ".claude/commands/arena-create.md",
            ".claude/commands/arena-join.md",
            ".claude/commands/arena-status.md"
        ]

        for file_path in command_files:
            path = Path(file_path)
            with open(path, 'r') as f:
                content = f.read()

            # Check for allowed-tools specification
            assert "allowed-tools:" in content, f"{file_path} should specify allowed tools"

            # Check for reasonable tool permissions
            assert "Bash" in content or "bash" in content, f"{file_path} should allow Bash for external commands"

            # Should not allow unrestricted tool access
            assert "allowed-tools: *" not in content, f"{file_path} should not allow all tools unrestricted"