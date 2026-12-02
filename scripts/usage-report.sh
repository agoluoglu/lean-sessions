#!/bin/bash
# Usage by main sessions and subagents over the last N days (default 7), from local transcripts.
# "Sent" is everything the model read each turn (input + cache writes + cache reads); cache reads are billed at about a tenth.
days="${1:-7}"
case "$days" in ''|*[!0-9]*) days=7;; esac
find ~/.claude/projects -name '*.jsonl' -mtime "-$days" -print0 |
while IFS= read -r -d '' f; do
  kind=main; case "$f" in */subagents/*) kind=sub;; esac
  grep '"type":"assistant"' "$f" | jq -r --arg k "$kind" --arg f "$f" \
    'select(.message.usage) | [$k, $f, .message.id, (.message.usage.input_tokens // 0), (.message.usage.cache_creation_input_tokens // 0), (.message.usage.cache_read_input_tokens // 0), (.message.usage.output_tokens // 0)] | @tsv' 2>/dev/null
done | sort -u -t$'\t' -k3,3 | awk -F'\t' '
  { if (!(($1, $2) in seen)) { seen[$1, $2]=1; sessions[$1]++ }; fresh[$1]+=$4+$5; read[$1]+=$6; out[$1]+=$7; turns[$1]++ }
  END {
    printf "%-5s %9s %6s %12s %12s %10s\n", "kind", "sessions", "turns", "fresh_in", "cache_read", "output"
    for (k in turns) { printf "%-5s %9d %6d %11.1fM %11.1fM %9.1fM\n", k, sessions[k], turns[k], fresh[k]/1e6, read[k]/1e6, out[k]/1e6 }
  }'
