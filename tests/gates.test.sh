#!/bin/bash
# Tests for the hook scripts: skill gate, reviewer gate, subagent standards and wrap-up gate.
# Run: tests/gates.test.sh
here="$(cd "$(dirname "$0")" && pwd)"
fixtures="$here/fixtures"
skill_gate="$here/../scripts/skill-gate.sh"
wrap_up_gate="$here/../scripts/wrap-up-gate.sh"
reviewer_gate="$here/../scripts/reviewer-gate.sh"
subagent_standards="$here/../scripts/subagent-standards.sh"
failures=0

# Prints the hook input for an edit of $2 by the session whose transcript is $1; $3 is an agent id.
edit_input() {
  jq -nc --arg t "$1" --arg f "$2" --arg a "${3:-}" \
    '{session_id:"s1", transcript_path:$t, cwd:"/repo", tool_name:"Edit", tool_input:{file_path:$f}}
     + (if $a == "" then {} else {agent_id:$a, agent_type:"general-purpose"} end)'
}

# Prints the hook input for a Bash call running command $2 in the session whose transcript is $1.
bash_input() {
  jq -nc --arg t "$1" --arg c "$2" \
    '{session_id:"s1", transcript_path:$t, cwd:"/repo", tool_name:"Bash", tool_input:{command:$c}}'
}

notebook_input() {
  jq -nc --arg t "$1" --arg f "$2" \
    '{session_id:"s1", transcript_path:$t, cwd:"/repo", tool_name:"NotebookEdit", tool_input:{notebook_path:$f, new_source:"x = 1"}}'
}

# Prints the hook input for a subagent dispatch: $1 description, $2 prompt, $3 subagent_type (none when empty).
agent_input() {
  jq -nc --arg d "$1" --arg p "$2" --arg s "${3:-}" \
    '{session_id:"s1", transcript_path:"/x.jsonl", cwd:"/repo", tool_name:"Agent",
      tool_input:({description:$d, prompt:$p} + (if $s == "" then {} else {subagent_type:$s} end))}'
}

subagent_start_input() {
  jq -nc --arg a "$1" \
    '{session_id:"s1", transcript_path:"/x.jsonl", cwd:"/repo", hook_event_name:"SubagentStart", agent_id:"agent-1", agent_type:$a}'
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

out=$(notebook_input "$fixtures/no-skill.jsonl" /repo/analysis.ipynb | "$skill_gate")
expect "a notebook edit without coding-standards is denied" deny "$out"

out=$(notebook_input "$fixtures/coding-standards.jsonl" /repo/analysis.ipynb | "$skill_gate")
expect "a notebook edit with coding-standards is allowed" allow "$out"

run_bash_gate() { bash_input "$1" "$2" | "$skill_gate"; }

while IFS= read -r command; do
  out=$(run_bash_gate "$fixtures/no-skill.jsonl" "$command")
  expect "bash write is denied: $command" deny "$out"
done <<'COMMANDS'
echo 'x' > src/count.ts
printf 'x' >> /repo/src/count.ts
echo hi >src/count.ts
cd /repo && echo x > "src/my count.ts"
echo x | tee src/count.ts
echo x | tee -a src/count.ts other.txt
cat a.txt >| src/count.ts
sudo tee src/count.ts < input.txt
sed -i '' 's/a/b/' src/count.ts
sed -i.bak -e 's/a/b/' src/count.ts
perl -pi -e 's/a/b/' src/count.py
cat > src/count.ts <<'EOF'
cat <<EOF > src/count.ts
echo x | sudo -u root tee src/count.ts
bash -c "echo y > src/count.ts"
env FOO=1 sh -c 'echo y > src/count.ts'
zsh -lc "cd /repo && echo y >> src/count.ts"
cp src/a.txt src/count.ts
mv old.txt src/count.ts
install -m 644 build.txt src/count.ts
cp -t src a/count.ts
mv -t src/ x/count.ts
cp a/count.ts src/
COMMANDS

out=$(run_bash_gate "$fixtures/no-skill.jsonl" "$(printf 'cat > src/count.ts <<EOF\nconst a = 1;\nEOF')")
expect "a heredoc with a body written into a code file is denied" deny "$out"
expect_reason "bash denial names the file" "src/count.ts" "$out"

out=$(run_bash_gate "$fixtures/no-skill.jsonl" "echo x > src/Card.tsx")
expect_reason "a bash write to a UI file needs ui-standards" "lean-sessions:ui-standards" "$out"

out=$(run_bash_gate "$fixtures/coding-standards.jsonl" "echo x > src/count.ts")
expect "a bash write after loading coding-standards is allowed" allow "$out"

while IFS= read -r command; do
  out=$(run_bash_gate "$fixtures/no-skill.jsonl" "$command")
  expect "read-only or ungated bash passes: $command" allow "$out"
done <<'COMMANDS'
cat src/count.ts
grep -rn "a > b.ts" src
grep -n '=> x.ts' src/count.ts
git diff main..HEAD -- src/count.ts
node src/count.ts > /dev/null
node src/count.ts 2>&1 | head
node src/count.ts > /dev/null 2>&1
ls >&2
echo x > notes.txt
echo x > /tmp/x.ts
echo x > /private/tmp/claude-501/scratchpad/x.ts
echo x > ~/.claude/hooks/x.sh
sed -n 's/a/b/p' src/count.ts
perl -ne 'print if /x/' src/count.ts
git diff > change.diff
cat <<EOF | grep x
bash -c "cat src/count.ts"
cp src/count.ts /tmp/count.ts
git commit -m "docs: bash -c 'echo > a.ts' is now caught"
grep "run sh -c 'echo > x.ts'" src
rg -n 'run with sh -c "echo > a.ts"' .
echo "use bash -c 'cat > a.ts'" | wc
COMMANDS

out=$(run_bash_gate "$fixtures/no-skill.jsonl" "$(printf 'cat <<EOF > notes.md\nwrite > src/count.ts here\nEOF')")
expect "a heredoc body that mentions a redirect is not a write" allow "$out"

out=$(run_bash_gate "$fixtures/no-skill.jsonl" "$(printf 'cat <<< "x" > a.txt\necho y > src/count.ts')")
expect "a here-string does not hide the lines after it" deny "$out"

out=$(run_bash_gate "$fixtures/no-skill.jsonl" "$(printf 'echo $((1<<2))\necho y > src/count.ts')")
expect "a shift does not hide the lines after it" deny "$out"

expect_finds() {
  local found
  found=$(printf '%s' "$1" | "$here/../scripts/bash-written-files.sh")
  if [ "$found" = "$2" ]; then echo "ok   $1 writes $2"; else echo "FAIL $1: wanted '$2', got '$found'"; failures=$((failures + 1)); fi
}
expect_finds 'bash -c "echo y > src/b.ts"' src/b.ts
expect_finds 'cp src/a.ts /tmp/a.ts' /tmp/a.ts
expect_finds 'cp -t src a/count.ts' src/count.ts
expect_finds 'cp fixtures/a.ts src' "$(printf 'src\nsrc/a.ts')"
expect_finds 'cp a.ts b.ts' b.ts
expect_finds '/bin/sh -c "echo > a.ts"' a.ts
expect_finds "dash -c 'echo > a.ts'" a.ts
expect_finds "/usr/bin/env bash -c 'echo > a.ts'" a.ts
expect_finds "sed -ie -E 's/a/b/' src/count.ts" src/count.ts
expect_finds 'FOO=1 sudo -u root bash -c "echo y > src/b.ts"' src/b.ts

out=$(agent_input "Review task 3" "Review the diff 1a2b..3c4d against the plan." | "$reviewer_gate")
expect "a review dispatched with no subagent_type is denied" deny "$out"
expect_reason "reviewer denial names the standards reviewer" "lean-sessions:standards-reviewer" "$out"
expect_reason "reviewer denial asks for the diff" "diff" "$out"

out=$(agent_input "Spec compliance check" "You are a code reviewer. Check the diff." general-purpose | "$reviewer_gate")
expect "a review asked for in the prompt of a general-purpose agent is denied" deny "$out"

out=$(agent_input "Code-review task 2" "Check it" other-plugin:code-reviewer | "$reviewer_gate")
expect "another plugin's reviewer type is denied" deny "$out"

out=$(agent_input "Review task 3" "Review the diff." lean-sessions:standards-reviewer | "$reviewer_gate")
expect "a review by the standards reviewer is allowed" allow "$out"

out=$(agent_input "Review auth" "Review it." repo:other | LEAN_SESSIONS_REVIEWERS="repo:security-reviewer, repo:other" "$reviewer_gate")
expect "a type listed in LEAN_SESSIONS_REVIEWERS is allowed" allow "$out"

for type in Explore claude-code-guide web-fetch Plan; do
  out=$(agent_input "Review the docs" "Review the hooks docs and report." "$type" | "$reviewer_gate")
  expect "read-only lookup type $type may review docs" allow "$out"
done

out=$(agent_input "Implement task 3" "Build the preview page and its tests." general-purpose | "$reviewer_gate")
expect "a dispatch that is not a review is allowed" allow "$out"

out=$(agent_input "Implement task 3" "Implement task 3, then do a self-review of your work before you report." general-purpose | "$reviewer_gate")
expect "an implementer asked to self-review is allowed" allow "$out"

out=$(agent_input "Self-review task 3" "Look over your own diff." general-purpose | "$reviewer_gate")
expect "a self-review description is allowed" allow "$out"

out=$(agent_input "Fix the findings the reviewer raised" "Fix the findings the reviewer raised in src/count.ts." general-purpose | "$reviewer_gate")
expect "fixing a reviewer's findings is allowed" allow "$out"

out=$(agent_input "Address review findings" "Address the review findings below." general-purpose | "$reviewer_gate")
expect "addressing review findings is allowed" allow "$out"

out=$(agent_input "Find where reviews are stored" "Find where reviews are stored in this repo." general-purpose | "$reviewer_gate")
expect "a lookup that mentions reviews is allowed" allow "$out"

out=$(agent_input "Check task 3" "$(printf 'Implement nothing.\nLater a reviewer will read this.')" general-purpose | "$reviewer_gate")
expect "review words after the prompt's opening do not count" allow "$out"

out=$(agent_input "Spec compliance" "Please review the diff 1a2b..3c4d against the plan." general-purpose | "$reviewer_gate")
expect "a prompt that opens with a review request is denied" deny "$out"

for description in "Final code review" "Task 3 review" "Spec compliance review for Task 3"; do
  out=$(agent_input "$description" "Look at the diff 1a2b..3c4d." general-purpose | "$reviewer_gate")
  expect "a review description is denied: $description" deny "$out"
done

for opening in "You are reviewing code changes for task 3." "Act as a code reviewer for task 3." "Please do a code review of the diff 1a2b..3c4d."; do
  out=$(agent_input "Task 3" "$opening" general-purpose | "$reviewer_gate")
  expect "a review prompt opening is denied: $opening" deny "$out"
done

out=$(agent_input "Lint fixes" "Review and fix the lint errors in src." general-purpose | "$reviewer_gate")
expect "review and fix is fixing, not a review" allow "$out"

out=$(agent_input "Review task 3" "Review it." | LEAN_SESSIONS_GATES=off "$reviewer_gate")
expect "LEAN_SESSIONS_GATES=off turns the reviewer gate off" allow "$out"

out=$(agent_input "Review task 3" "Review it." | PATH=/nonexistent /bin/bash "$reviewer_gate")
expect "without jq the reviewer gate lets the dispatch through" allow "$out"

out=$(subagent_start_input general-purpose | "$subagent_standards")
expect_reason "a new subagent is told to load coding-standards" "lean-sessions:coding-standards" "$out"
expect_reason "a new subagent is told to load ui-standards for UI files" "lean-sessions:ui-standards" "$out"
expect_reason "the context is SubagentStart additionalContext" '"hookEventName":"SubagentStart"' "$out"

out=$(subagent_start_input general-purpose | LEAN_SESSIONS_UI_SKILLS="repo-ui" "$subagent_standards")
expect_reason "LEAN_SESSIONS_UI_SKILLS replaces the UI skills in the context" "repo-ui" "$out"

out=$(subagent_start_input lean-sessions:standards-reviewer | "$subagent_standards")
if [ -z "$out" ]; then echo "ok   the standards reviewer gets no context"; else echo "FAIL the standards reviewer gets no context: $out"; failures=$((failures + 1)); fi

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
