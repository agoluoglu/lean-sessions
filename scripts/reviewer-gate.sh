#!/bin/bash
# PreToolUse (Agent|Task): send every code review to lean-sessions:standards-reviewer, whichever
# skill or plugin dispatches it. Other reviewer types pass when LEAN_SESSIONS_REVIEWERS lists them.
[ "$LEAN_SESSIONS_GATES" = "off" ] && exit 0
command -v jq >/dev/null || exit 0
input=$(cat)
type=$(echo "$input" | jq -r '.tool_input.subagent_type // empty')
# A review is what the agent is asked to do, so only the description and the prompt's opening
# (first line, first sentence) count: an implementer told to self-review, to fix a reviewer's
# findings, or to look up where reviews live is not a review.
openings=$(echo "$input" | jq -r '
  .tool_input.description // "",
  ((.tool_input.prompt // "") | split("\n")[0] | split(". ")[0])')
boundary='[^[:alnum:]_]'
# Fixing is not reviewing: self-reviews, fixing or addressing findings, "review and fix".
fixing="self[- ]review|^[[:space:]]*(fix|address|apply|resolve|respond)($boundary|\$)|(^|$boundary)review and fix($boundary|\$)"
# "Review the diff", "Please do a code review", "Code-review task 2".
review_verb="^[[:space:]]*(please[[:space:]]+)?(do[[:space:]]+(a|an|the)[[:space:]]+)?((code|spec|final|branch|quality|standards|pr|diff)[- ])?review(ing)?($boundary|\$)"
# "Final code review", "Task 3 review", "Spec compliance review for Task 3", "a code review of".
review_noun="(^|$boundary)review([[:space:]]+(of|for)($boundary|\$)|[[:space:]]*\$)"
# "You are a code reviewer", "You are reviewing", "Act as a code reviewer".
reviewer_role="(^|$boundary)(you are|act as)($boundary[^.]*)?$boundary(reviewer|reviewing)($boundary|\$)"
is_review=0
while IFS= read -r opening; do
  echo "$opening" | grep -Eiq "$fixing" && continue
  echo "$opening" | grep -Eiq "$review_verb|$review_noun|$reviewer_role" && is_review=1
done <<< "$openings"
[ "$is_review" = 1 ] || exit 0

# Read-only agents may "review the docs" or a spec; they cannot review a diff against the standards.
allowed="lean-sessions:standards-reviewer,Explore,Plan,claude-code-guide,web-fetch,${LEAN_SESSIONS_REVIEWERS:-}"
IFS=',' read -ra allowed_types <<< "$allowed"
for allowed_type in "${allowed_types[@]}"; do
  allowed_type=$(echo "$allowed_type" | tr -d '[:space:]')
  [ -n "$allowed_type" ] && [ "$type" = "$allowed_type" ] && exit 0
done

jq -nc --arg reason "Code reviews go to lean-sessions:standards-reviewer, not ${type:-an untyped agent}. Dispatch the Agent tool again with subagent_type \"lean-sessions:standards-reviewer\", and put the task's spec or the branch's plan and the diff range (for example git diff <base>..HEAD) or a diff file in the prompt. A new reviewer for every review." \
  '{hookSpecificOutput:{hookEventName:"PreToolUse", permissionDecision:"deny", permissionDecisionReason:$reason}}'
