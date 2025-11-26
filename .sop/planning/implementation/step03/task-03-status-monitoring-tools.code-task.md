# Task: Status & Monitoring Tools

## Description
Add competition status and monitoring tools to the MCP server for tracking competition progress, agent participation, and real-time competition state. These tools provide visibility into competition lifecycle and help Claude models monitor and manage ongoing competitions.

## Background
Competition monitoring is essential for providing real-time feedback to users and Claude models about competition progress, participant status, and overall system health. Status and monitoring tools need to provide comprehensive information while maintaining efficient data access patterns.

## Reference Documentation
**Required:**
- Design: ../../design/detailed-design.md

**Additional References (if relevant to this task):**
- Step 3.2 completion (core competition tools)
- ../../research/claude-cli-integration.md (for monitoring patterns)

**Note:** You MUST read the detailed design document before beginning implementation. Read additional references as needed for context.

## Technical Requirements
1. Implement `get_competition_status` tool with room_id parameter for detailed competition information
2. Create `list_active_competitions` tool for discovering available competitions
3. Build `get_agent_status` tool for tracking individual agent participation and performance
4. Add `get_competition_leaderboard` tool for real-time ranking and score information
5. Implement `monitor_competition` tool for real-time competition updates and events
6. Create status filtering and pagination capabilities for large competition sets

## Dependencies
- Step 3.1 completion (FastMCP server infrastructure)
- Step 3.2 completion (core competition tools)
- Competition state management and data access patterns
- Real-time monitoring and event system understanding

## Implementation Approach
1. Implement get_competition_status tool with comprehensive competition state information
2. Create list_active_competitions tool with filtering and search capabilities
3. Build get_agent_status tool for detailed agent participation history
4. Add get_competition_leaderboard tool with ranking and scoring information
5. Implement monitor_competition tool for real-time event streaming
6. Create efficient data access patterns with proper caching and optimization

## Acceptance Criteria

1. **Competition Status Tool Working**
   - Given a valid room_id is provided
   - When get_competition_status tool is called
   - Then it returns comprehensive competition information including participants, state, and timeline

2. **Active Competitions Listing Functional**
   - Given various filter criteria are provided
   - When list_active_competitions tool is called
   - Then it returns filtered competition list with pagination and sorting capabilities

3. **Agent Status Monitoring Working**
   - Given agent_id and optional competition filters are provided
   - When get_agent_status tool is called
   - Then it returns detailed agent information including current competitions and performance metrics

4. **Leaderboard Tool Operational**
   - Given competition_id and optional ranking filters are provided
   - When get_competition_leaderboard tool is called
   - Then it returns current rankings with scores and participant statistics

5. **Real-time Monitoring Functional**
   - Given competition monitoring is requested
   - When monitor_competition tool is called
   - Then it provides real-time updates and event notifications for competition changes

6. **Data Access Efficiency**
   - Given multiple monitoring operations are performed
   - When status tools are called frequently
   - Then they maintain performance with appropriate caching and optimization

7. **Unit Test Coverage**
   - Given the status and monitoring tools implementation
   - When running monitoring tests
   - Then all status functions have >90% test coverage including performance and edge cases

## Metadata
- **Complexity**: Medium
- **Labels**: Status Monitoring, Competition Tracking, Real-time Updates, Data Access
- **Required Skills**: MCP tool development, data access patterns, real-time monitoring, performance optimization