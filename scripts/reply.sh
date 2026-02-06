#!/bin/bash
# reply.sh — Write a reply to the clawback watcher
# Usage: reply.sh "the reply text"
# Usage: reply.sh --status

CLAWBACK_DIR="/workspace/.clawback"
STATE_FILE="$CLAWBACK_DIR/state.json"
REPLY_FILE="$CLAWBACK_DIR/reply.md"

if [ ! -f "$STATE_FILE" ]; then
  echo "No active Claude Code session."
  exit 0
fi

STATUS=$(cat "$STATE_FILE" | grep -o '"status"[[:space:]]*:[[:space:]]*"[^"]*"' | head -1 | grep -o '"[^"]*"$' | tr -d '"')

if [ "$1" = "--status" ]; then
  cat "$STATE_FILE"
  exit 0
fi

if [ -z "$1" ]; then
  echo "Usage: reply.sh \"reply text\""
  exit 1
fi

case "$STATUS" in
  waiting_for_reply)
    printf '%s' "$1" > "$REPLY_FILE"
    echo "Sent to Claude Code."
    ;;
  running)
    echo "Claude Code is still working. Try again when it finishes."
    ;;
  idle)
    echo "No active Claude Code session."
    ;;
  *)
    echo "Unknown status: $STATUS"
    ;;
esac
