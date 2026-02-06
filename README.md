# Clawback 🦞

> **Early experiment.** This is a personal project built for a very specific setup. It may not work for you, it may break, and it will definitely have rough edges. Use at your own risk.

Clawback is a bridge between [Claude Code](https://claude.ai/code) running locally on your laptop and [OpenClaw](https://openclaw.dev) (aka ClawdBot) on Telegram. It lets you kick off long-running Claude Code tasks, get notified on Telegram when they finish, and reply with follow-up instructions from your phone.

## What This Is (and Isn't)

This is a hack I built to solve my own problem: I want to start Claude Code on my laptop, walk away, and steer it from my phone. It's a bash script, an OpenClaw skill, and some filesystem polling held together with duct tape.

It is **not** a polished tool. It assumes:
- You're running OpenClaw with a Telegram bot
- You have Claude Code CLI installed
- You're comfortable with bash scripts and config files
- You only need one session at a time

If that sounds like you, read on.

## How It Works

```
You (laptop)                          You (phone)
    │                                     │
    ▼                                     ▼
clawback start "fix the bug"         ┌──────────┐
    │                                │ Telegram │
    ▼                                └────┬─────┘
┌──────────────┐                          │
│ Claude Code  │── runs task ──┐          │
│ (headless)   │               │          │
└──────────────┘               ▼          │
                          Notification ───► "Done: Fixed auth middleware"
                               │          │
                               │     cc: looks good, ship it
                               │          │
                          reply.md ◄──────┘ (via OpenClaw)
                               │
                          Claude Code resumes
                               │
                          Next notification...
```

**Two components:**

1. **`clawback` CLI** (runs on your laptop) — manages Claude Code sessions, sends Telegram notifications, polls for replies
2. **OpenClaw skill** (runs in OpenClaw's Docker container) — routes `cc:` messages from Telegram to the clawback watcher

**Optional:**

3. **Claude Code plugin** — Stop hook that auto-sends Telegram notifications when *any* Claude Code session ends (even without the clawback wrapper)

## Prerequisites

- [Claude Code](https://claude.ai/code) CLI installed
- [OpenClaw](https://openclaw.dev) running with Telegram configured
- `jq` and `curl` installed
- Your Telegram chat ID (message [@userinfobot](https://t.me/userinfobot) to get it)

## Quick Start

```bash
git clone https://github.com/jawnty/clawback.git
cd clawback

# Make executable and add to PATH
chmod +x clawback
ln -sf "$(pwd)/clawback" ~/bin/clawback

# Initialize
clawback init <your_chat_id>

# Install OpenClaw skill
clawback install

# (Optional) Install Claude Code plugin
clawback plugin-install
```

Restart your OpenClaw gateway after installing the skill.

## Usage

### Start a session

```bash
cd ~/projects/my-app
clawback start "Fix the login bug in the auth middleware"
```

Claude Code runs headlessly. When it finishes, you get a Telegram notification with:
- Success/error status
- Project name and duration
- Git diff summary
- Result excerpt

### Reply from Telegram

Send a message starting with `cc:` to continue the session:

```
cc: looks good, now add tests for the auth fix
```

OpenClaw routes the reply to clawback, which resumes Claude Code with your message.

### Check status

```bash
clawback status
```

### Stop a session

```bash
clawback stop
```

## All Commands

| Command | Description |
|---------|-------------|
| `clawback init <chat_id>` | One-time setup (auto-detects OpenClaw sandbox) |
| `clawback start "prompt"` | Start a Claude Code session with monitoring |
| `clawback status` | Show current session state |
| `clawback stop` | Kill running session |
| `clawback install` | Install OpenClaw skill for `cc:` replies |
| `clawback uninstall` | Remove OpenClaw skill |
| `clawback plugin-install` | Install Claude Code Stop hook plugin |
| `clawback plugin-uninstall` | Remove Claude Code plugin |

## Claude Code Plugin

The optional plugin adds a Stop hook that fires whenever any Claude Code session ends — not just ones started via `clawback start`. It reads the session transcript, captures git changes, and sends a Telegram notification.

Useful for getting notified even during interactive Claude Code sessions.

## Configuration

| Environment Variable | Description |
|---------------------|-------------|
| `OPENCLAW_SANDBOX` | Override sandbox path (default: auto-detect) |

Runtime files are stored in `<sandbox>/.clawback/` and are gitignored.

## Limitations

- One session at a time (single global state file)
- Requires OpenClaw with Telegram — no standalone mode
- macOS and Linux only (uses `date -j` with macOS fallback)
- The OpenClaw agent sometimes ignores skill instructions and tries to handle `cc:` messages itself — the SKILL.md uses forceful language to mitigate this, but it's not 100%
- No encryption on the shared filesystem — state and replies are plaintext

## Architecture

Clawback bridges two environments through a shared filesystem:

```
Host: ~/.openclaw/sandboxes/*/.clawback/   ←→   Container: /workspace/.clawback/
```

- **Sending notifications**: Uses the Telegram Bot API `sendMessage` endpoint directly (stateless, safe for multiple callers)
- **Receiving replies**: OpenClaw owns `getUpdates`. The `cc:` skill routes replies by writing `reply.md` to the shared directory.

## Troubleshooting

**"No OpenClaw sandbox found"** — Set `OPENCLAW_SANDBOX` to your sandbox path, or ensure `~/.openclaw/sandboxes/` exists with at least one sandbox.

**Agent says "can't access clawback files"** — The `.clawback/` directory must be inside the sandbox workspace (`/workspace/.clawback/` in the container). `clawback init` handles this automatically.

**Skill not picked up** — Run `clawback install` (clears the skill cache) and restart your OpenClaw gateway. You may also need to reset the agent's DM session if it has stale context.

**Plugin not firing** — Run `clawback plugin-install` and restart Claude Code.

## License

MIT
