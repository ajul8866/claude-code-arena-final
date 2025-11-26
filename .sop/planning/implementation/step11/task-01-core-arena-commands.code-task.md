# Task: Core Arena Commands

## Description
Implement `/arena create`, `/arena join`, and `/arena status` commands with exact implementations, argument validation, and error handling as specified in the requirements. These commands provide the core competition management functionality.

## Background
Core arena commands are the primary interface for users to create and participate in AI coding competitions. They must follow exact specifications with proper argument parsing, validation, and user feedback to ensure a seamless competition experience.

## Reference Documentation
**Required:**
- Design: ../../design/detailed-design.md

**Additional References (if relevant to this task):**
- Step 2 completion (command framework and validation)
- Step 4 and 5 completion (competition and agent systems)
- CLI command implementation patterns and best practices

**Note:** You MUST read the detailed design document before beginning implementation. Read additional references as needed for context.

## Technical Requirements
1. Implement `/arena create` command with exact markdown format and examples from requirements
2. Create `/arena join` command with competition room participation functionality
3. Build `/arena status` command for competition monitoring and progress tracking
4. Add argument validation with exact error handling from requirements
5. Create command scripts with proper shell script execution and output capture
6. Implement command help text and usage examples as specified

## Dependencies
- Step 2 completion (command framework and validation system)
- Competition service integration from Step 4
- Agent management system from Step 5
- Shell scripting and CLI command patterns

## Implementation Approach
1. Create `/arena create` command with exact markdown structure and argument validation
2. Implement `/arena join` command with room ID validation and agent registration
3. Build `/arena status` command with competition status display and participant information
4. Add comprehensive error handling with exact validation logic from requirements
5. Create supporting shell scripts with proper error handling and output formatting
6. Implement help text and examples with clear usage instructions

## Acceptance Criteria

1. **Arena Create Command Working**
   - Given valid competition parameters are provided
   * When `/arena create` is executed
   * Then competition is created successfully with room ID returned and proper feedback

2. **Arena Join Command Functional**
   - Given valid room ID and agent name are provided
   * When `/arena join` is executed
   * Then agent is registered for competition with confirmation message

3. **Arena Status Command Active**
   - Given competition room ID is provided
   * When `/arena status` is executed
   * Then current competition status and participant information are displayed

4. **Argument Validation Working**
   - Given invalid arguments are provided
   * When validation occurs
   * Then error messages match exactly the format from requirements with proper help text

5. **Command Scripts Executed**
   * Given commands are invoked
   * When shell scripts run
   * Then they execute properly with output capture and error handling

6. **Help Text Complete**
   * Given commands need help information
   * When help is displayed
   * Then usage examples and descriptions are properly formatted and informative

7. **Unit Test Coverage**
   * Given the core arena commands implementation
   * When running command tests
   * Then all command functions have >90% test coverage including validation scenarios

## Metadata
- **Complexity**: Medium
- **Labels**: CLI Commands, Competition Management, Argument Validation, Shell Scripting, User Experience
- **Required Skills**: CLI command development, shell scripting, argument validation, user interface design