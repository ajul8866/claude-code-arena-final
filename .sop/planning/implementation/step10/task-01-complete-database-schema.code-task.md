# Task: Complete Database Schema

## Description
Design and implement the exact database schema with competitions, agents, submissions tables and all specified columns, constraints, and relationships as defined in the requirements.

## Background
A comprehensive database schema is essential for storing all competition data, agent information, and submission details with proper relationships and constraints. The schema must match exactly what's specified in the requirements to ensure data integrity and optimal performance.

## Reference Documentation
**Required:**
- Design: ../../design/detailed-design.md

**Additional References (if relevant to this task):**
- Previous steps (competition service, agent management, quality analysis)
- PostgreSQL database design best practices
- Database normalization and relationship patterns

**Note:** You MUST read the detailed design document before beginning implementation. Read additional references as needed for context.

## Technical Requirements
1. Implement competitions table with exact schema including all columns, types, and constraints
2. Create agents table with all specified fields, JSONB columns, and relationships
3. Build submissions table with execution results, quality analysis, and ranking fields
4. Create foreign key relationships between tables with proper constraints
5. Implement table constraints and check constraints for data validation
6. Add all required indexes for performance optimization as specified

## Dependencies
- Previous steps completion (data models from competition and agent services)
- PostgreSQL database server and connection
- Database design and SQL knowledge
- Relationship and constraint understanding

## Implementation Approach
1. Create competitions table with exact schema including UUID primary key and all specified columns
2. Build agents table with JSONB columns for capabilities and supported languages
3. Implement submissions table with execution results, quality metrics, and ranking data
4. Create foreign key relationships between competitions, agents, and submissions tables
5. Add all specified constraints and check constraints for data validation
6. Implement performance indexes as specified for common query patterns

## Acceptance Criteria

1. **Competitions Table Exact Match**
   - Given competitions table is created
   * When schema is inspected
   * Then it matches exactly the requirements with all columns, types, and constraints

2. **Agents Table Complete**
   - Given agents table is implemented
   * When agent data is stored
   * Then all fields including JSONB capabilities, rating, and statistics are properly stored

3. **Submissions Table Comprehensive**
   - Given submissions table is created
   * When submission data is recorded
   * Then execution results, quality analysis, and ranking data are stored correctly

4. **Relationships Working**
   - Given tables have foreign key relationships
   * When data is queried
   * Then relationships between competitions, agents, and submissions work properly

5. **Constraints Enforced**
   - Given data validation is needed
   * When constraints are checked
   * Then check constraints and foreign keys enforce data integrity properly

6. **Indexes Created**
   - Given performance indexes are specified
   * When database is optimized
   * Then all required indexes are created with correct columns and ordering

7. **Unit Test Coverage**
   - Given the database schema implementation
   * When running schema tests
   * Then all table operations have >90% test coverage including constraint validation

## Metadata
- **Complexity**: High
- **Labels**: Database Schema, PostgreSQL, Table Design, Foreign Keys, Constraints, Indexes
- **Required Skills**: SQL database design, PostgreSQL, relationship modeling, constraint definition, performance optimization