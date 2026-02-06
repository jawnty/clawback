# Clawback

Steer Claude Code sessions from your phone via Telegram and OpenClaw.

## What This Repo Is

Clawback lets you start long-running Claude Code tasks on your laptop, get notified on Telegram when they finish, and reply with follow-up instructions from your phone. It bridges Claude Code (laptop) and OpenClaw (phone) through a shared filesystem.

## If a User Asks You to Set This Up

Walk them through these steps in order. Verify each step before moving to the next.

### Prerequisites Check

1. **Claude Code CLI** — run `claude --version` to verify
2. **OpenClaw** — check `~/.openclaw/openclaw.json` exists and has `.channels.telegram.botToken` set
3. **jq** — run `jq --version` (install with `brew install jq` on macOS)
4. **curl** — run `curl --version` (usually pre-installed)
5. **Telegram chat ID** — user needs their personal chat ID. They can get it by messaging @userinfobot on Telegram.

### Installation

```bash
# 1. Make the CLI executable and add to PATH
chmod +x clawback
ln -sf "$(pwd)/clawback" ~/bin/clawback

# 2. Initialize (auto-detects OpenClaw sandbox)
./clawback init <their_telegram_chat_id>

# 3. Install OpenClaw skill (routes cc: messages)
./clawback install

# 4. Optional: Install Claude Code plugin (auto-notify on any session end)
./clawback plugin-install
```

After `install`, the user must restart their OpenClaw gateway for the skill to take effect.

### Verify It Works

```bash
# Check status (should say "idle")
./clawback status

# Start a test session
cd /tmp && mkdir clawback-test && cd clawback-test && git init
./clawback start "Create a file called hello.txt containing 'hello world'"

# User should receive a Telegram notification when it finishes
# From Telegram, reply: cc: add a second line saying goodbye
# Session should resume and send another notification
```

## Repo Structure

```
clawback              CLI script (the main entry point)
SKILL.md              OpenClaw skill definition (routes cc: messages)
scripts/reply.sh      Runs inside OpenClaw's Docker container
claude-plugin/        Claude Code Stop hook plugin (optional)
├── .claude-plugin/
│   └── plugin.json
└── hooks/
    ├── hooks.json
    └── on-stop.sh
```

## How It Works

1. `clawback start "prompt"` runs `claude -p "prompt" --output-format json --dangerously-skip-permissions` headlessly
2. When Claude Code finishes, clawback parses the JSON output for session_id and result
3. It sends a Telegram notification via the Bot API (using the bot token from OpenClaw's config)
4. It updates `state.json` to `waiting_for_reply` and polls for `reply.md`
5. When the user sends `cc: <reply>` on Telegram, OpenClaw's skill runs `reply.sh` which writes `reply.md`
6. Clawback picks up the reply and resumes with `claude -p --resume $SESSION_ID "<reply>"`
7. Loop continues until the user runs `clawback stop`

## Key Architecture Details

- **Shared filesystem**: The `.clawback/` directory lives inside the OpenClaw sandbox workspace. On the host it's at `~/.openclaw/sandboxes/*/.clawback/`, in the container it's at `/workspace/.clawback/`.
- **Telegram ownership**: Clawback only *sends* messages (via `sendMessage`, which is stateless). OpenClaw owns `getUpdates` (message receiving). No conflict.
- **Sandbox trust**: OpenClaw's agent only trusts `/workspace/` paths. The reply script uses `/workspace/.clawback/` accordingly.
- **Skill installation**: `clawback install` copies SKILL.md + scripts/ to `~/.openclaw/skills/clawback/` and clears the skillsSnapshot cache so OpenClaw reloads.

## Environment Variables

| Variable | Description |
|----------|-------------|
| `OPENCLAW_SANDBOX` | Override sandbox path (default: auto-detect from `~/.openclaw/sandboxes/`) |
