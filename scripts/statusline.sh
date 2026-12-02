#!/bin/bash
# Status line: model, context tokens against the handover limit.
input=$(cat)
model=$(echo "$input" | jq -r '.model.display_name // "Claude"')
transcript=$(echo "$input" | jq -r '.transcript_path // empty')
limit="${CLAUDE_HANDOVER_TOKENS:-250000}"
tokens=$("$(dirname "$0")/context-tokens.sh" "$transcript")
case "$limit" in ''|*[!0-9]*|0) limit=250000;; esac
case "$tokens" in ''|*[!0-9]*) tokens=0;; esac
echo "${model} | context $(( $tokens / 1000 ))k of $(( limit / 1000 ))k handover ($(( $tokens * 100 / limit ))%)"
