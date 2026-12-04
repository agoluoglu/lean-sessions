#!/bin/bash
# PreToolUse (Agent|Task): send every code review to lean-sessions:standards-reviewer, whichever
# skill or plugin dispatches it. Other reviewer types pass when LEAN_SESSIONS_REVIEWERS lists them.
[ "$LEAN_SESSIONS_GATES" = "off" ] && exit 0
command -v jq >/dev/null || exit 0
input=$(cat)
type=$(echo "$input" | jq -r '.tool_input.subagent_type // empty')
request=$(echo "$input" | jq -r '[.tool_input.description, .tool_input.prompt] | map(. // "") | join("\n")')

echo "$request" | grep -Eiq '(^|[^[:alnum:]_])review(er|ers|s|ed|ing)?([^[:alnum:]_]|$)' || exit 0

# Read-only lookup agents may "review the docs"; they cannot review a diff against the standards.
allowed="lean-sessions:standards-reviewer,Explore,claude-code-guide,web-fetch,${LEAN_SESSIONS_REVIEWERS:-}"
IFS=',' read -ra allowed_types <<< "$allowed"
for allowed_type in "${allowed_types[@]}"; do
  allowed_type=$(echo "$allowed_type" | tr -d '[:space:]')
  [ -n "$allowed_type" ] && [ "$type" = "$allowed_type" ] && exit 0
done

jq -nc --arg reason "Code reviews go to lean-sessions:standards-reviewer, not ${type:-an untyped agent}. Dispatch the Agent tool again with subagent_type \"lean-sessions:standards-reviewer\", and put the task's spec or the branch's plan and the diff range (for example git diff <base>..HEAD) or a diff file in the prompt. A new reviewer for every review." \
  '{hookSpecificOutput:{hookEventName:"PreToolUse", permissionDecision:"deny", permissionDecisionReason:$reason}}'
