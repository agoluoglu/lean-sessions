# lean-sessions

A Claude Code plugin for shorter, cheaper sessions that don't lose detail.

## What it does

- **Handover instead of compaction.** Once you run setup, automatic compaction is off, both for long sessions and when a session sits idle. When a session's context passes a limit (250k tokens by default), it stops, wraps up and writes a 3 to 5 sentence handover for the next session.
- **Wrap-up.** Before the handover, the session:
  - lets a running subagent finish, since it has its own context, and starts nothing new;
  - stops the servers, containers, browsers and background tasks it started;
  - closes the issues its merged work resolved;
  - removes the worktrees whose work is merged.
- **One questions file.** Questions go in a numbered file you can open and answer at any point. Chat only says what's new, so open questions stop being repeated.
- **Cheaper subagents.**
  - Read-only lookups run on Sonnet.
  - Implementers take a batch of related tasks each.
  - Every report is capped at a set length.
- **A fresh reviewer per task.** `standards-reviewer` (Opus, medium effort) reviews each task's diff, then the whole branch before the PR. It checks the spec first, then quality, and does at most two rounds after fixes.
- **Standards.**
  - `coding-standards`: find the reference, name it, test first, decision records, a report.
  - `ui-standards`: library parts first, one token file, look at each screen before calling it done.
  - `build-glossary`: gives each product concept one word, so code and copy use the same word.
  - `enforce`: lists every written rule, finds what already holds it, and adds a type, lint rule, test, hook or CI step for the rest, each proven by a case that fails. It reports the rules only judgement can hold.
- **Gates.** Two hooks hold the rules that sessions skipped most:
  - an edit to a code file is refused until the agent making it, lead or subagent, has loaded `coding-standards`; a UI file (`.tsx`, `.jsx`, `.css`, `.scss`, `.vue`, `.svelte`, `.html`) also needs the UI skills;
  - when a session that merged a pull request goes to stop before `wrap-up` has run after the merge, the hook holds the stop once and asks for the wrap-up.

## Install

```
claude plugin marketplace add agoluoglu/lean-sessions
claude plugin install lean-sessions@lean-sessions
```

Then start a new session and run `/lean-sessions:setup`. A plugin can't change your settings by itself, so setup does it with your consent: it turns compaction off, sets the handover limit and the status line, and reviews which plugins cost the most tokens.

## Settings

- `CLAUDE_HANDOVER_TOKENS` (in `env` in settings): the context size at which a session wraps up. The default is 250000.
- `LEAN_SESSIONS_UI_SKILLS`: a comma-separated list of the skills a UI edit needs, replacing the default `lean-sessions:ui-standards`. Set it in a repo's `.claude/settings.json` when the repo has its own design-system skill, for example `"lean-sessions:ui-standards,my-design-system"`.
- `LEAN_SESSIONS_GATES=off`: turns both gates off.
- A repo's own CLAUDE.md wins over these rules where they differ.

## Measuring it

Run `scripts/usage-report.sh 7` before and after installing. It reads your local transcripts and prints sessions, turns and tokens for main sessions and for subagents. It makes no model calls.

## Requirements

`jq`, plus `gh` for closing issues.
