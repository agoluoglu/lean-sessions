---
name: wrap-up
description: Use when a session is finishing - its work is done, the handover hook fired, or it is about to write a handover. Lets running subagents finish, stops every other process the session started, closes the issues its merged work resolved, removes merged worktrees, then writes the handover.
---

# Wrap up a session

Do the steps in order. Each step checks its result; a step that cannot finish is named in the handover.

## 1. Stop what this session started

Read `<scratchpad>/started.md`. For each line, stop the item and check that it stopped:

| Item | Stop | Check |
| --- | --- | --- |
| Dev server | `kill <pid>` | `lsof -i :<port>` prints nothing |
| Container | `docker stop <id>` | `docker ps -q --filter id=<id>` prints nothing |
| Playwright browser | `browser_close` | no browser left open by this session |
| Background shell, Monitor | `TaskStop <id>` | it is no longer listed as running |
| Subagent | wait for its report (below) | its report has arrived |
| Wakeup, cron, loop | `CronDelete <id>`, or `ScheduleWakeup` with `stop: true` | `CronList` no longer lists it |

- A subagent that is still working (an implementer, a reviewer, a research agent) is not stopped: it has its own context, so the session's limit does not apply to it. Wait for its report, then name its result in the handover: what it built, and that it is not yet reviewed if no reviewer ran. Stop a subagent only when the user asks or it is stuck.
- Stop only what this session started. A process the list doesn't name may belong to another session or to the user; leave it, and mention it if it looks forgotten.
- If there is no started list, look for what this session started from its own tool calls: background Bash, `npm run dev`, `docker run`, browser sessions.

## 2. Close finished issues

- For each issue this session's work resolved, check that the fix is merged (`gh pr view <n> --json state`).
- If the PR body said `Closes #<issue>`, check that the issue closed. Otherwise close it with a comment that links the merged PR.
- Leave an issue open when its work is not merged, or when it was opened for work deliberately not done. Name it in the handover.

## 3. Remove merged worktrees

For each worktree this session created:

- **Check first:** `git -C <path> status --porcelain` prints nothing, and the branch's PR is merged (or `git branch --merged <base>` lists it).
- **Then remove:**
  1. `git worktree remove <path>`;
  2. `git branch -d <branch>`;
  3. delete the remote branch, if the merge did not.
- Never remove a worktree that has uncommitted changes, unmerged commits, or that another session uses. Name it in the handover instead.
- Run `git worktree prune` at the end.

## 4. Write the handover

The handover is 3 to 5 sentences:

- the goal;
- the branch and worktree, if one is left;
- what is done and verified, and what is not;
- the next step;
- the full path of the questions file, if it has open items;
- anything from steps 1 to 3 that could not be stopped, closed or removed.

Then stop.
