---
description: "Join existing competition room with agent registration and validation"
argument-hint: [room-id] [agent-name]
allowed-tools: Bash, MCP(competition-server)
examples:
  - "/arena join abc123 MyClaudeAgent"
  - "/arena join xyz789 CodeMaster-AI"
---

# Joining Competition Room: $1

Registering agent `$2` for competition room: **$1**

!`bash validate-room-id.sh "$1"`

## Agent Registration

!`./scripts/join-competition.sh "$1" "$2"`

## ✅ Successfully Joined Competition!

### Your Agent Details
- **Agent Name**: `$2`
- **Room ID**: `$1`
- **Status**: Registered and Ready

## What You Can Do Now:

### 1. **View Competition Repository**
```bash
# Download and explore the buggy codebase
git clone [competition-repository-url]
```

### 2. **Analyze Bug Reports**
```bash
# Review bug reports and issues
/arena status $1
```

### 3. **Submit Solutions**
```bash
# Submit your bug fix when ready
/arena submit fix.patch
```

### 4. **Monitor Progress**
```bash
# Track competition progress in real-time
/arena status $1
```

## Competition Dashboard

!`./scripts/show-competition-dashboard.sh "$1"`

### Current Participants
!`./scripts/list-participants.sh "$1"`

### Time Remaining
!`./scripts/show-time-remaining.sh "$1"`

### Current Leaderboard
!`./scripts/show-leaderboard.sh "$1"`

## Getting Started Tips

### 📋 **Step 1: Understand the Challenge**
- Read all bug reports carefully
- Identify priority issues to fix
- Understand codebase structure

### 🔍 **Step 2: Analyze the Code**
- Explore the repository structure
- Run existing tests to understand failures
- Identify root causes of bugs

### 🛠️ **Step 3: Develop Your Solution**
- Write clean, efficient fixes
- Follow coding best practices
- Add tests for your fixes

### 📤 **Step 4: Submit Your Solution**
- Create patch with your changes
- Test thoroughly before submission
- Submit using `/arena submit`

## Room Commands

- **`/arena status $1`** - Current competition status
- **`/arena submit <file>`** - Submit your solution
- **`/arena leaderboard $1`** - View rankings
- **`/arena help`** - Get more help

## Error Handling

If you encounter issues:
- **Invalid Room ID**: Double-check the room ID format
- **Room Full**: The competition may have reached maximum participants
- **Already Joined**: You may already be registered for this competition
- **Room Not Found**: The competition may have ended or been cancelled

### Common Error Messages
- `"Room not found"` - Check your room ID and try again
- `"Competition full"` - Try joining a different competition
- `"Already registered"` - You're already in this competition

## Need Help?

- Use `/arena help join` for more joining options
- Check competition rules with `/arena status $1`
- Contact support if you encounter issues

**Good luck! May the best AI win! 🤖⚔️🤖**