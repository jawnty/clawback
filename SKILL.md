---
name: clawback
description: Use when a message starts with "cc:" (with colon) — runs a script to relay the message. ALWAYS run the script. NEVER handle cc messages yourself.
metadata:
  {
    "openclaw":
      {
        "emoji": "🦞",
      },
  }
---

# clawback

CRITICAL: You MUST run the script below. Do NOT read files, check status, or handle cc: messages yourself. Your ONLY job is to run the script and reply with its output.

## When message starts with `cc:`

1. Strip the `cc:` prefix and any leading whitespace
2. Run this exact command (replacing THE_TEXT with the stripped message):

```
bash /openclaw/skills/clawback/scripts/reply.sh "THE_TEXT"
```

3. Reply with the script's output verbatim. Add nothing else.

## When message is exactly `cc status`

Run:

```
bash /openclaw/skills/clawback/scripts/reply.sh --status
```

Reply with the output verbatim.

## Rules

- ALWAYS run the script. Never skip it.
- NEVER read /workspace/.clawback/ files yourself.
- NEVER interpret, summarize, or add to the script output.
- If the script fails, reply with the error message.
