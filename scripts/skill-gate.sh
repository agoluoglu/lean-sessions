#!/bin/bash
# PreToolUse (Edit|Write|MultiEdit|NotebookEdit|Bash): refuse a write to a code file until the
# acting agent has loaded the standards skills. For Bash, the files are the ones the command writes.
[ "$LEAN_SESSIONS_GATES" = "off" ] && exit 0
# Without its tools the gate cannot read the transcript, so it lets the write through.
command -v jq >/dev/null && command -v perl >/dev/null || exit 0
input=$(cat)
tool=$(echo "$input" | jq -r '.tool_name // empty')
transcript=$(echo "$input" | jq -r '.transcript_path // empty')
session=$(echo "$input" | jq -r '.session_id // empty')
agent=$(echo "$input" | jq -r '.agent_id // empty')

case "$tool" in
  Bash) files=$(echo "$input" | jq -r '.tool_input.command // empty' | "$(dirname "$0")/bash-written-files.sh");;
  NotebookEdit) files=$(echo "$input" | jq -r '.tool_input.notebook_path // empty');;
  *) files=$(echo "$input" | jq -r '.tool_input.file_path // empty');;
esac

gated_files=""
needs_ui=0
while IFS= read -r file; do
  case "$file" in
    ''|/tmp/*|/private/tmp/*|"$HOME"/.claude/*|'~/.claude/'*|'$HOME/.claude/'*) continue;;
  esac
  extension=$(echo "${file##*.}" | tr '[:upper:]' '[:lower:]')
  case "$extension" in
    tsx|jsx|css|scss|vue|svelte|html) needs_ui=1;;
    ts|js|mjs|cjs|sql|py|go|rs|rb|sh|ipynb) ;;
    *) continue;;
  esac
  gated_files="${gated_files:+$gated_files, }$file"
done <<< "$files"
[ -z "$gated_files" ] && exit 0

# A subagent is held to its own transcript, so the lead's loads do not cover it.
if [ -n "$agent" ]; then
  agent_transcript="$(dirname "$transcript")/${session}/subagents/agent-${agent}.jsonl"
  [ -f "$agent_transcript" ] && transcript="$agent_transcript"
fi

required="lean-sessions:coding-standards"
if [ "$needs_ui" = 1 ]; then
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
jq -nc --arg reason "Load ${missing_list} before writing ${gated_files}: invoke each with the Skill tool, follow it, then retry." \
  '{hookSpecificOutput:{hookEventName:"PreToolUse", permissionDecision:"deny", permissionDecisionReason:$reason}}'
