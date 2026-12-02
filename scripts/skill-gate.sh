#!/bin/bash
# PreToolUse (Edit|Write|MultiEdit): refuse a code edit until the acting agent has loaded the standards skills.
[ "$LEAN_SESSIONS_GATES" = "off" ] && exit 0
# Without its tools the gate cannot read the transcript, so it lets the edit through.
command -v jq >/dev/null && command -v perl >/dev/null || exit 0
input=$(cat)
file=$(echo "$input" | jq -r '.tool_input.file_path // empty')
transcript=$(echo "$input" | jq -r '.transcript_path // empty')
session=$(echo "$input" | jq -r '.session_id // empty')
agent=$(echo "$input" | jq -r '.agent_id // empty')

case "$file" in
  ''|/tmp/*|/private/tmp/*|"$HOME"/.claude/*) exit 0;;
esac

extension=$(echo "${file##*.}" | tr '[:upper:]' '[:lower:]')
case "$extension" in
  tsx|jsx|css|scss|vue|svelte|html) is_ui=1;;
  ts|js|mjs|cjs|sql|py|go|rs|rb|sh) is_ui=0;;
  *) exit 0;;
esac

# A subagent is held to its own transcript, so the lead's loads do not cover it.
if [ -n "$agent" ]; then
  agent_transcript="$(dirname "$transcript")/${session}/subagents/agent-${agent}.jsonl"
  [ -f "$agent_transcript" ] && transcript="$agent_transcript"
fi

required="lean-sessions:coding-standards"
if [ "$is_ui" = 1 ]; then
  ui_skills="${LEAN_SESSIONS_UI_SKILLS:-lean-sessions:ui-standards}"
  required="$required $(echo "$ui_skills" | tr ',' ' ')"
fi

set -f
missing=""
for skill in $required; do
  [ "$("$(dirname "$0")/skill-loaded-line.sh" "$transcript" "$skill")" -gt 0 ] || missing="$missing $skill"
done
[ -z "$missing" ] && exit 0

missing_list=$(echo $missing | sed 's/ /, /g')
jq -nc --arg reason "Load ${missing_list} before editing ${file}: invoke each with the Skill tool, follow it, then retry this edit." \
  '{hookSpecificOutput:{hookEventName:"PreToolUse", permissionDecision:"deny", permissionDecisionReason:$reason}}'
