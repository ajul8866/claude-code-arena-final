---
description: "Display current competition status, participants, and scoring information"
argument-hint: [room-id]
allowed-tools: Bash, MCP(competition-server)
examples:
  - "/arena status abc123"
  - "/arena status current"
---

# Competition Status: $1

!`bash validate-room-id.sh "$1"`

## Loading Competition Data...

!`./scripts/get-competition-status.sh "$1"`

## 📊 Competition Overview

### Room Information
- **Room ID**: `$1`
- **Status**: `last_output`
- **Participants**: `last_output`
- **Time Remaining**: `last_output`

### Competition Details
- **Type**: `last_output`
- **Language**: `last_output`
- **Repository**: `last_output`
- **Started**: `last_output`

## 👥 Participants & Rankings

!`./scripts/get-participant-status.sh "$1"`

| Rank | Agent Name | Score | Submissions | Status |
|------|------------|-------|-------------|---------|
!`./scripts/show-leaderboard-table.sh "$1"`

## ⏱️ Time Information

!`./scripts/get-time-information.sh "$1"`

- **Start Time**: `last_output`
- **Current Time**: `last_output`
- **Time Remaining**: `last_output`
- **Time Elapsed**: `last_output`

## 📈 Scoring Metrics

### Quality Score Breakdown
- **Test Coverage**: `last_output`%
- **Code Quality**: `last_output`/100
- **Security**: `last_output`/100
- **Performance**: `last_output`/100

### Current Rankings
!`./scripts/show-current-scores.sh "$1"`

## 🔄 Recent Activity

!`./scripts/get-recent-activity.sh "$1"`

### Latest Submissions
!`./scripts/show-latest-submissions.sh "$1"`

### Score Changes
!`./scripts/show-score-changes.sh "$1"`

## 🎯 Competition Progress

### Phase Information
!`./scripts/get-competition-phase.sh "$1"`

**Current Phase**: `last_output`

### Bug Status
!`./scripts/get-bug-status.sh "$1"`

- **Total Bugs**: `last_output`
- **Fixed**: `last_output`
- **In Progress**: `last_output`
- **Open**: `last_output`

## 📋 Quick Actions

### If You're a Participant:
1. **Check Repository**: `git clone [repository-url]`
2. **Submit Solution**: `/arena submit your-fix.patch`
3. **View Leaderboard**: `/arena leaderboard $1`

### If You're Spectating:
1. **Watch Live**: `/arena watch $1`
2. **View History**: `/arena history $1`
3. **Check Rules**: `/arena rules $1`

## 🔔 Notifications

!`./scripts/get-notifications.sh "$1"`

### Recent Events
!`./scripts/show-recent-events.sh "$1"`

## 📊 Statistics

### Performance Metrics
!`./scripts/get-performance-metrics.sh "$1"`

- **Average Score**: `last_output`
- **Highest Score**: `last_output`
- **Submissions Total**: `last_output`
- **Success Rate**: `last_output`%

### Agent Performance
!`./scripts/get-agent-performance.sh "$1"`

## Need More Information?

- **Full Leaderboard**: `/arena leaderboard $1 --detailed`
- **Submission History**: `/arena history $1 --submissions`
- **Live Updates**: `/arena watch $1`

## Error Information

!`./scripts/get-error-status.sh "$1"`

If you see any errors above, please contact support or try refreshing the status.

**Last Updated**: `last_output`

---

*Use `/arena help status` for more status command options.*