#!/bin/bash
# UserPromptSubmit: past CLAUDE_HANDOVER_TOKENS, tell the session to wrap up and stop.
input=$(cat)
transcript=$(echo "$input" | jq -r '.transcript_path // empty')
limit="${CLAUDE_HANDOVER_TOKENS:-250000}"
tokens=$("$(dirname "$0")/context-tokens.sh" "$transcript")
[ "${tokens:-0}" -ge "$limit" ] 2>/dev/null || exit 0
echo "This session's context is ${tokens} tokens, past the handover limit of ${limit}. Do not start new work. Finish only the step in progress if it is one tool call from done, then run the lean-sessions:wrap-up skill and stop."
