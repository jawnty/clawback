#!/bin/bash
#
# on-stop.sh — Claude Code Stop hook
# Sends a Telegram notification when a Claude Code session ends.
#
# Receives hook input JSON on stdin with: session_id, transcript_path, cwd
#

OPENCLAW_CONFIG="$HOME/.openclaw/openclaw.json"

# Read hook input from stdin
HOOK_INPUT=$(cat)
SESSION_ID=$(echo "$HOOK_INPUT" | jq -r '.session_id // empty' 2>/dev/null)
TRANSCRIPT_PATH=$(echo "$HOOK_INPUT" | jq -r '.transcript_path // empty' 2>/dev/null)
CWD=$(echo "$HOOK_INPUT" | jq -r '.cwd // empty' 2>/dev/null)

# Find clawback config (auto-detect sandbox)
find_config() {
  local sandboxes_dir="$HOME/.openclaw/sandboxes"
  if [ -n "${OPENCLAW_SANDBOX:-}" ]; then
    echo "$OPENCLAW_SANDBOX/.clawback/config.json"
    return
  fi
  if [ -d "$sandboxes_dir" ]; then
    local first
    first=$(ls -1d "$sandboxes_dir"/*/ 2>/dev/null | head -1)
    if [ -n "$first" ]; then
      echo "${first%/}/.clawback/config.json"
      return
    fi
  fi
}

CONFIG_FILE=$(find_config)

# Bail silently if not configured
if [ -z "$CONFIG_FILE" ] || [ ! -f "$CONFIG_FILE" ]; then
  exit 0
fi
if [ ! -f "$OPENCLAW_CONFIG" ]; then
  exit 0
fi

# Read config
CHAT_ID=$(jq -r '.chat_id // empty' "$CONFIG_FILE" 2>/dev/null)
BOT_TOKEN=$(jq -r '.channels.telegram.botToken // empty' "$OPENCLAW_CONFIG" 2>/dev/null)

if [ -z "$CHAT_ID" ] || [ -z "$BOT_TOKEN" ]; then
  exit 0
fi

# Extract project name from cwd
PROJECT_NAME=$(basename "${CWD:-$(pwd)}")

# Extract last assistant result from transcript
RESULT=""
if [ -n "$TRANSCRIPT_PATH" ] && [ -f "$TRANSCRIPT_PATH" ]; then
  # Get the last assistant message from the JSONL transcript
  RESULT=$(tac "$TRANSCRIPT_PATH" 2>/dev/null | while IFS= read -r line; do
    role=$(echo "$line" | jq -r '.role // empty' 2>/dev/null)
    if [ "$role" = "assistant" ]; then
      # Extract text content from the message
      echo "$line" | jq -r '
        if .message.content then
          [.message.content[] | select(.type == "text") | .text] | join("\n")
        elif .content then
          if (. | type) == "string" then .content
          else [.content[] | select(.type == "text") | .text] | join("\n")
          end
        else empty
        end
      ' 2>/dev/null
      break
    fi
  done)
fi

# Truncate result
if [ ${#RESULT} -gt 500 ]; then
  RESULT="${RESULT:0:500}..."
fi

# Get git changes
FILES_CHANGED=""
if [ -n "$CWD" ] && [ -d "$CWD" ]; then
  FILES_CHANGED=$(cd "$CWD" && git diff --stat HEAD 2>/dev/null || true)
fi

# Build notification
NOTIFICATION="Claude Code session ended

Project: ${PROJECT_NAME}
Session: ${SESSION_ID:0:8}"

if [ -n "$FILES_CHANGED" ]; then
  NOTIFICATION="${NOTIFICATION}

${FILES_CHANGED}"
fi

if [ -n "$RESULT" ]; then
  NOTIFICATION="${NOTIFICATION}

> ${RESULT}"
fi

# Send notification
curl -s -X POST "https://api.telegram.org/bot${BOT_TOKEN}/sendMessage" \
  -d chat_id="$CHAT_ID" \
  --data-urlencode "text=$NOTIFICATION" > /dev/null 2>&1

exit 0
