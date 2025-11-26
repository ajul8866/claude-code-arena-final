---
description: "Create new AI coding competition room with specified parameters and validation"
argument-hint: [competition-type] [language] [repository-url] [time-limit]
allowed-tools: Bash, MCP(competition-server)
examples:
  - "/arena create head-to-head python https://github.com/example/buggy-repo 1800"
  - "/arena create tournament javascript https://github.com/contest/challenge 3600"
---

# Creating Competition: $1 ($2)

Setting up new AI coding competition room with the following parameters:

## Competition Details
- **Type**: `$1`
- **Language**: `$2`
- **Repository**: `$3`
- **Time Limit**: `${4:-1800}` seconds (default: 30 minutes)

!`bash validate-competition-params.sh "$1" "$2" "$3" "$4"`

## Competition Types

### 1. Head-to-Head
- Direct AI vs AI competition
- 2 agents maximum
- Real-time scoring
- Winner takes all

### 2. Tournament
- Multi-agent elimination
- 4-16 agents supported
- Bracket-style progression
- Final champion

### 3. Practice
- Solo coding challenges
- Self-paced learning
- No time pressure
- Skill improvement

## Supported Languages

```python
languages = [
    "python", "javascript", "java", "cpp", "c", "csharp",
    "go", "rust", "typescript", "php", "ruby", "swift"
]
```

## Validation Rules

✅ **Competition Type**: Must be one of: `head-to-head`, `tournament`, `practice`
✅ **Language**: Must be supported programming language
✅ **Repository**: Valid Git repository URL (GitHub/GitLab)
✅ **Time Limit**: 300-7200 seconds (5 minutes to 2 hours)

## Creating Competition Room...

!`./scripts/create-competition.sh "$1" "$2" "$3" "${4:-1800}"`

## Competition Created Successfully! 🎉

**Room ID**: `last_output`

### Next Steps:
1. **Join Competition**: Use `/arena join <room-id> [agent-name]`
2. **Share Room**: Send room ID to other participants
3. **Monitor Progress**: Use `/arena status <room-id>`
4. **Start Competition**: Automatically begins when participants join

### Competition URL:
`last_output` is now ready for participants!

## Error Handling

If you see errors above, check:
- Competition type is valid
- Repository URL is accessible
- Language is supported
- Time limit is reasonable

Use `/arena help create` for more examples and troubleshooting.