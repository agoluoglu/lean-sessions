#!/bin/bash
# Stop: refuse to stop when a pull request was merged after the last lean-sessions:wrap-up load.
[ "$LEAN_SESSIONS_GATES" = "off" ] && exit 0
command -v jq >/dev/null && command -v perl >/dev/null || exit 0
input=$(cat)
[ "$(echo "$input" | jq -r '.stop_hook_active // false')" = "true" ] && exit 0
transcript=$(echo "$input" | jq -r '.transcript_path // empty')
[ -f "$transcript" ] || exit 0

# A merge is a Bash call whose command runs gh pr merge; prose that mentions it is not.
merge_line=$(perl -ne '
  $last = $. if index($_, "gh pr merge") >= 0 && /"name":"Bash","input":\{"command":"(?:[^"\\]|\\.)*gh pr merge/;
  END { print($last // 0) }
' "$transcript")
[ "${merge_line:-0}" -gt 0 ] || exit 0
wrap_up_line=$("$(dirname "$0")/skill-loaded-line.sh" "$transcript" "lean-sessions:wrap-up")
[ "$merge_line" -gt "$wrap_up_line" ] || exit 0

jq -nc '{decision:"block", reason:"A pull request was merged in this session and lean-sessions:wrap-up has not run since. Run it now."}'
