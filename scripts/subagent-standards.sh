#!/bin/bash
# SubagentStart: tell every new subagent to load the standards skills before it writes code,
# whichever skill or plugin dispatched it. The standards reviewer preloads them, so it is skipped.
command -v jq >/dev/null || exit 0
type=$(jq -r '.agent_type // empty')
[ "$type" = "lean-sessions:standards-reviewer" ] && exit 0

ui_skills=$(echo "${LEAN_SESSIONS_UI_SKILLS:-lean-sessions:ui-standards}" | sed 's/ *, */, /g')
jq -nc --arg context "lean-sessions: before you edit or write any code file, load lean-sessions:coding-standards with the Skill tool and follow it. Before a UI file (.tsx, .jsx, .css, .scss, .vue, .svelte, .html), also load ${ui_skills}. The lead session's loads do not cover you: load them yourself, or a hook refuses the write." \
  '{hookSpecificOutput:{hookEventName:"SubagentStart", additionalContext:$context}}'
