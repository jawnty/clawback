---
name: clawback
description: Use when a message starts with "cc:" (with colon) — routes the user's reply to an active Claude Code session running on their laptop via a script.
metadata:
  {
    "openclaw":
      {
        "emoji": "🦞",
      },
  }
---

# clawback — Route Replies to Claude Code

When a message starts with `cc:`, run the reply script. Do NOT execute the task yourself.

## Instructions

**When message starts with `cc:`:**

Strip the `cc:` prefix and any leading space, then run:

```
/openclaw/skills/clawback/scripts/reply.sh "THE REPLY TEXT HERE"
```

Reply to the user with whatever the script outputs. Nothing else.

**When message is `cc status`:**

Run:

```
/openclaw/skills/clawback/scripts/reply.sh --status
```

Reply with the output.

## Examples

User says: `cc: skip the tests and move on`
→ Run: `/openclaw/skills/clawback/scripts/reply.sh "skip the tests and move on"`
→ Reply with script output.

User says: `cc: looks good, ship it`
→ Run: `/openclaw/skills/clawback/scripts/reply.sh "looks good, ship it"`
→ Reply with script output.

User says: `cc status`
→ Run: `/openclaw/skills/clawback/scripts/reply.sh --status`
→ Reply with output.
