#!/bin/bash
# Tests for scripts/skill-gate.sh and scripts/wrap-up-gate.sh. Run: tests/gates.test.sh
here="$(cd "$(dirname "$0")" && pwd)"
fixtures="$here/fixtures"
skill_gate="$here/../scripts/skill-gate.sh"
wrap_up_gate="$here/../scripts/wrap-up-gate.sh"
failures=0

# Prints the hook input for an edit of $2 by the session whose transcript is $1; $3 is an agent id.
edit_input() {
  jq -nc --arg t "$1" --arg f "$2" --arg a "${3:-}" \
    '{session_id:"s1", transcript_path:$t, cwd:"/repo", tool_name:"Edit", tool_input:{file_path:$f}}
     + (if $a == "" then {} else {agent_id:$a, agent_type:"general-purpose"} end)'
}

stop_input() {
  jq -nc --arg t "$1" --argjson active "${2:-false}" \
    '{session_id:"s1", transcript_path:$t, stop_hook_active:$active}'
}

# expect <name> <allow|deny|block> <output>
expect() {
  local verdict=allow
  echo "$3" | grep -q '"permissionDecision":"deny"' && verdict=deny
  echo "$3" | grep -q '"decision":"block"' && verdict=block
  if [ "$verdict" = "$2" ]; then echo "ok   $1"; else echo "FAIL $1: wanted $2, got $verdict: $3"; failures=$((failures + 1)); fi
}

expect_reason() {
  if echo "$3" | grep -qF "$2"; then echo "ok   $1"; else echo "FAIL $1: reason lacks '$2': $3"; failures=$((failures + 1)); fi
}

run_skill_gate() { edit_input "$@" | "$skill_gate"; }

out=$(run_skill_gate "$fixtures/no-skill.jsonl" /repo/src/count.ts)
expect "main session without coding-standards is denied" deny "$out"
expect_reason "denial names the missing skill" "lean-sessions:coding-standards" "$out"
expect_reason "denial says to use the Skill tool" "Skill tool" "$out"

out=$(run_skill_gate "$fixtures/coding-standards.jsonl" /repo/src/count.ts)
expect "main session with coding-standards may edit code" allow "$out"

out=$(run_skill_gate "$fixtures/slash-command.jsonl" /repo/src/count.ts)
expect "a typed slash command counts as loaded" allow "$out"

out=$(run_skill_gate "$fixtures/preloaded-skill.jsonl" /repo/src/count.ts)
expect "a skill preloaded by agent frontmatter counts as loaded" allow "$out"

out=$(run_skill_gate "$fixtures/load-quoted-in-tool-result.jsonl" /repo/src/count.ts)
expect "a load quoted inside a tool result does not count" deny "$out"

out=$(run_skill_gate "$fixtures/skill-named-in-text.jsonl" /repo/src/count.ts)
expect "a skill named only in prose does not count" deny "$out"

out=$(run_skill_gate "$fixtures/session/s1.jsonl" /repo/src/count.ts a2)
expect "subagent without the skill is denied though the lead loaded it" deny "$out"

out=$(run_skill_gate "$fixtures/session/s1.jsonl" /repo/src/count.ts a1)
expect "subagent that loaded the skill may edit code" allow "$out"

out=$(run_skill_gate "$fixtures/no-skill.jsonl" /repo/src/count.ts a9)
expect "subagent with no transcript file falls back to the session's" deny "$out"

out=$(run_skill_gate "$fixtures/coding-standards.jsonl" /repo/src/Card.tsx)
expect "a UI file needs ui-standards too" deny "$out"
expect_reason "UI denial names ui-standards" "lean-sessions:ui-standards" "$out"

out=$(run_skill_gate "$fixtures/coding-and-ui-standards.jsonl" /repo/src/Card.tsx)
expect "a UI file with both skills may be edited" allow "$out"

out=$(LEAN_SESSIONS_UI_SKILLS="repo-ui" run_skill_gate "$fixtures/coding-standards-and-repo-ui.jsonl" /repo/src/app.css)
expect "LEAN_SESSIONS_UI_SKILLS replaces the default UI skills" allow "$out"

out=$(LEAN_SESSIONS_UI_SKILLS="repo-ui, other-ui" run_skill_gate "$fixtures/coding-standards-and-repo-ui.jsonl" /repo/src/app.css)
expect "every skill in LEAN_SESSIONS_UI_SKILLS is required" deny "$out"
expect_reason "override denial names the missing one" "other-ui" "$out"

for path in /repo/README.md /repo/notes.txt /repo/package.json /tmp/x.ts /private/tmp/claude-501/scratchpad/x.ts "$HOME/.claude/hooks/x.sh"; do
  out=$(run_skill_gate "$fixtures/no-skill.jsonl" "$path")
  expect "ungated path passes: $path" allow "$out"
done

input=$(edit_input "$fixtures/no-skill.jsonl" /repo/src/count.ts)
out=$(echo "$input" | PATH=/nonexistent /bin/bash "$skill_gate")
expect "without jq or perl the skill gate lets the edit through" allow "$out"

# A PATH that holds jq and the shell tools but no perl.
no_perl=$(mktemp -d)
for tool in cat jq dirname tr sed; do ln -s "$(command -v "$tool")" "$no_perl/$tool"; done
out=$(echo "$input" | PATH="$no_perl" /bin/bash "$skill_gate")
expect "without perl alone the skill gate lets the edit through" allow "$out"
out=$(stop_input "$fixtures/merge-no-wrap-up.jsonl" | PATH="$no_perl" /bin/bash "$wrap_up_gate")
expect "without perl the wrap-up gate lets the session stop" allow "$out"
rm -rf "$no_perl"

out=$(LEAN_SESSIONS_UI_SKILLS="*" run_skill_gate "$fixtures/coding-standards.jsonl" /repo/src/app.css)
expect_reason "a glob in LEAN_SESSIONS_UI_SKILLS is not expanded" "*" "$out"

out=$(LEAN_SESSIONS_GATES=off run_skill_gate "$fixtures/no-skill.jsonl" /repo/src/count.ts)
expect "LEAN_SESSIONS_GATES=off turns the skill gate off" allow "$out"

out=$(stop_input "$fixtures/merge-no-wrap-up.jsonl" | "$wrap_up_gate")
expect "stop after a merge with no wrap-up is blocked" block "$out"
expect_reason "block names wrap-up" "lean-sessions:wrap-up" "$out"

out=$(stop_input "$fixtures/wrap-up-after-merge.jsonl" | "$wrap_up_gate")
expect "wrap-up after the merge lets the session stop" allow "$out"

out=$(stop_input "$fixtures/merge-after-wrap-up.jsonl" | "$wrap_up_gate")
expect "a merge after the last wrap-up is blocked" block "$out"

out=$(stop_input "$fixtures/no-skill.jsonl" | "$wrap_up_gate")
expect "no merge, no block" allow "$out"

out=$(stop_input "$fixtures/skill-named-in-text.jsonl" | "$wrap_up_gate")
expect "a merge named only in prose does not block" allow "$out"

out=$(stop_input "$fixtures/merge-no-wrap-up.jsonl" true | "$wrap_up_gate")
expect "stop_hook_active never blocks" allow "$out"

out=$(stop_input "$fixtures/merge-no-wrap-up.jsonl" | LEAN_SESSIONS_GATES=off "$wrap_up_gate")
expect "LEAN_SESSIONS_GATES=off turns the wrap-up gate off" allow "$out"

[ "$failures" -eq 0 ] && echo "all passed" || { echo "$failures failed"; exit 1; }
