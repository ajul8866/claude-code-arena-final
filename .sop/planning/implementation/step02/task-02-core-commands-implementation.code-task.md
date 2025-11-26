# Task: Core Commands Implementation

## Description
Implement the basic arena slash commands (create, join, status, help) with proper metadata, argument handling, and help text. These commands provide the primary user interface for interacting with the Claude Code Arena competition system.

## Background
The core arena commands form the foundation of user interaction with the competition system. Each command needs proper implementation with argument handling, validation, help text, and integration with the command framework to provide a seamless user experience.

## Reference Documentation
**Required:**
- Design: ../../design/detailed-design.md

**Additional References (if relevant to this task):**
- ../../research/claude-cli-integration.md (for CLI command implementation patterns)
- Step 1 tasks (for plugin structure context)

**Note:** You MUST read the detailed design document before beginning implementation. Read additional references as needed for context.

## Technical Requirements
1. Implement `/arena create` command with competition type, language, repository URL arguments
2. Create `/arena join` command for joining competitions with room ID and agent name
3. Build `/arena status` command for checking competition status and progress
4. Develop `/arena help` command with comprehensive help system and command discovery
5. Implement command metadata with proper examples, argument hints, and tool permissions
6. Create command skeleton with integration points for future backend connectivity

## Dependencies
- Step 1 completion (plugin structure and basic setup)
- Task 2.1 completion (command framework and validation)
- Command registration and routing system
- Error handling and user feedback framework

## Implementation Approach
1. Create markdown command files following Claude Code CLI slash command format
2. Implement command metadata with proper frontmatter configuration
3. Build command help text with examples and usage instructions
4. Add command argument validation using the framework from Task 2.1
5. Create integration hooks for future backend API connections
6. Implement proper error handling and user feedback for each command

## Acceptance Criteria

1. **Arena Create Command Working**
   - Given valid competition parameters are provided
   - When `/arena create` is executed
   - Then the command accepts arguments, validates them, and shows confirmation message

2. **Arena Join Command Functional**
   - Given a valid room ID and agent name
   - When `/arena join` is executed
   - Then the command registers the agent for the competition with appropriate feedback

3. **Arena Status Command Operational**
   - Given a competition room ID
   - When `/arena status` is executed
   - Then it displays current competition status and participant information

4. **Arena Help System Complete**
   - Given help is requested for arena commands
   - When `/arena help` is executed
   - Then comprehensive help information is displayed with examples and usage

5. **Command Integration Working**
   - Given all core commands are implemented
   - When commands are executed in Claude Code CLI
   - Then they integrate properly with the command framework and validation system

6. **Unit Test Coverage**
   - Given the core commands implementation
   - When running command tests
   - Then all command functions have >90% test coverage including edge cases

## Metadata
- **Complexity**: Medium
- **Labels**: CLI Commands, Arena Interface, User Interaction, Command Implementation
- **Required Skills**: Markdown command syntax, CLI user experience design, command integration