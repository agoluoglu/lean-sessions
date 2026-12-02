#!/bin/bash
# UserPromptSubmit: past CLAUDE_HANDOVER_TOKENS, tell the session to wrap up and stop.
input=$(cat)
transcript=$(echo "$input" | jq -r '.transcript_path // empty')
limit="${CLAUDE_HANDOVER_TOKENS:-250000}"
tokens=$("$(dirname "$0")/context-tokens.sh" "$transcript")
case "$limit" in ''|*[!0-9]*|0) limit=250000;; esac
case "$tokens" in ''|*[!0-9]*) tokens=0;; esac
[ "$tokens" -ge "$limit" ] || exit 0
echo "This session's context is ${tokens} tokens, past the handover limit of ${limit}. Do not start new work: no new task, subagent, reviewer or tool run. Finish only the step in progress if it is one tool call from done. A subagent already running has its own context, so let it finish and wait for its report; never stop it partway. Then run the lean-sessions:wrap-up skill and stop."
