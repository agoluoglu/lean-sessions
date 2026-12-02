#!/bin/bash
# Prints the context size, in tokens, of the main conversation in a transcript.
# The last main-thread assistant turn's input tokens are what the next turn re-sends.
transcript="$1"
[ -f "$transcript" ] || { echo 0; exit 0; }
grep '"type":"assistant"' "$transcript" | grep -v '"isSidechain":true' | tail -1 |
  jq -r '.message.usage | (.input_tokens // 0) + (.cache_creation_input_tokens // 0) + (.cache_read_input_tokens // 0)' 2>/dev/null || echo 0
