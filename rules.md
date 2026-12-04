# lean-sessions rules

These rules come from the lean-sessions plugin. A repo's own CLAUDE.md wins where it says something different.

These rules override workflow skills from other plugins. When any skill writes a plan or dispatches subagents, reviews go to `lean-sessions:standards-reviewer`, and every implementer prompt starts by telling the implementer to load the standards skills.

## Started list

- Keep `<scratchpad>/started.md`, one line for each thing this session starts and how to stop it:
  - a dev server: port and PID;
  - a container: its id;
  - a browser: Playwright, or a tab opened in Chrome;
  - a background shell, Monitor or subagent: the task id;
  - a scheduled wakeup, cron or loop: its id;
  - a worktree: its path and branch;
  - an issue opened for this session's own work: its number.
- Add the line when the thing starts. Remove it when the thing stops.

## Wrap-up and handover

Automatic compaction is off. Run the `lean-sessions:wrap-up` skill when any of these happens:
- the handover hook fires;
- the work is done;
- the session is large and has reached a natural stop.

When the handover hook fires, start nothing more, but do not stop a running implementer or other subagent partway: it has its own context, unaffected by the session's limit. Wait for its report, then wrap up. Stopping it leaves its work half-made and untested. Stop one only when the user asks or it is stuck.

The skill waits for running subagents, stops everything else on the started list, closes finished issues, removes merged worktrees, then writes a 3 to 5 sentence handover. Do not keep working after a handover.

When a pull request was merged after the last wrap-up, a hook holds the first stop and asks for the wrap-up. Run it, then stop.

## Questions file

- Questions that need the user's answer go in `<scratchpad>/questions.md`, never as a list in chat.
- On the first question, create the file, open it in the user's editor (`open -a "Visual Studio Code" <path>`, or the platform's equivalent), and give its full absolute path once.
- One entry per question:
  - a number that never changes;
  - the question;
  - enough context to answer it without the chat;
  - your recommendation;
  - `Status: open`.
- When a question is answered, move it under `## Answered` with the answer.
- In chat, name only what is new: "Q4 added to the questions file". Never re-list open questions.
- Background work and wakeups read the file before asking anything. A question already open is not asked again.
- Answers come in chat ("Q2: yes") or as edits to the file. Read the file before acting on an open item.

## Subagents

The lead session orchestrates, and subagents do the work. Each agent costs a full system prompt, so make every one count.

- **Lookups.** A known file or symbol: read it yourself. A sweep across unknown code: one Explore or lookup agent with `model: "sonnet"`. Plan mode uses at most one Explore agent, and none when the files are known.
- **Implementation.** Implementers run on the strongest model. One implementer takes a batch of related tasks, not one agent per task.
- **Prompts.** Every prompt names the files involved and caps the report (under 200 words: files changed, tests run, what was not verified).
- **Other workflows.** A skill from another plugin that dispatches implementers or reviewers follows these rules too. Its implementer prompts start with the instruction to load `lean-sessions:coding-standards` (and the UI skills for UI work). Its reviews go to `lean-sessions:standards-reviewer`, whatever agent type its template names. A hook refuses a review sent to another agent type.

## Reviews

- Spawn a new `lean-sessions:standards-reviewer` after every task, on that task's whole diff. Its prompt holds the task's spec or the branch's plan, and the diff range or a diff file.
- Every review goes to `lean-sessions:standards-reviewer`, including reviews that another plugin's workflow asks for. A plan names this agent wherever it calls for a review.
- Spawn one more on the whole branch before the PR.
- Never resume a reviewer.
- After fixes, a new reviewer reads the new diff, for at most 2 rounds. Findings still open after that go to the questions file.
- The lead decides which findings to fix. The reviewer never edits.

## Standards

- Code follows `lean-sessions:coding-standards`.
- UI follows `lean-sessions:ui-standards`.
- Product words come from the repo's glossary. Build one with `lean-sessions:build-glossary` if the repo has none.
- A rule held only in prose gets a check with `lean-sessions:enforce`: run it once per repo, and again for each rule added.
- A hook refuses a write to a code file (by Edit, Write, NotebookEdit, or a Bash redirect, `tee`, `sed -i` or `perl -i`) until the agent making it has loaded `lean-sessions:coding-standards`, and to a UI file until it has also loaded the UI skills. Each subagent loads them itself: the lead's loads do not cover it. A hook reminds every new subagent of this; still tell every implementer to load them first.
