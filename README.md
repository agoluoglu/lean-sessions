# lean-sessions

[![Claude Code plugin](https://img.shields.io/badge/Claude%20Code-plugin-D97757)](https://docs.claude.com/en/docs/claude-code/plugins)
[![Version](https://img.shields.io/badge/version-0.4.0-blue)](.claude-plugin/plugin.json)
[![License: MIT](https://img.shields.io/badge/license-MIT-green)](LICENSE)
[![Needs jq](https://img.shields.io/badge/needs-jq-lightgrey)](https://jqlang.org)

A Claude Code plugin for shorter, cheaper sessions that don't lose detail.

In early measurements, **the same amount of work cost about half the tokens** after installing it ([results](#results)).

- [How it works](#how-it-works)
- [Results](#results)
- [What's inside](#whats-inside)
- [Install](#install)
- [Settings](#settings)
- [Measuring it](#measuring-it)
- [Contributing](#contributing)

## How it works

Long sessions cost more than they look like they do. Every turn re-sends the whole context, so a session at 400k tokens pays for those 400k tokens on every reply. Compaction keeps the session going but loses detail. Subagents that each load the full plugin list multiply the cost.

lean-sessions keeps sessions short and lets them hand over cleanly:

1. **A session works.** Lookups go to cheap Sonnet subagents. Implementers take batches of tasks. A fresh reviewer checks each task's diff against the repo's rules, also when another plugin's workflow asks for the review.
2. **Questions wait in one file.** The session writes them to a numbered file you answer when you like, and chat only says what's new.
3. **At the limit, it wraps up.** On the first message after the context passes 250k tokens, the session stops starting new work, lets running subagents finish, stops what it started, and writes a 3 to 5 sentence handover.
4. **The next session starts small.** It begins from the handover and the repo's documents, not from a compacted summary.

Rules that sessions skipped are held by hooks, and a repo's own rules are held by checks that `enforce` adds.

## Results

These are early results from one developer's machine across all their projects, measured from local Claude Code transcripts. The plugin was installed on 2 December 2026, and these 22 hours are compared with the 22 hours before.

Commits are the unit of work. Most edits run through the shell, so a count of edit calls misses many of them.

| | 22 h before | 22 h after | Change |
| --- | --- | --- | --- |
| Commits | 101 | 163 | more work done |
| Tokens sent per commit | 8.1M | 3.8M | **−53%** |
| Fresh (uncached) input per edit | 170k | 108k | **−36%** |
| Tokens sent per output token | 1,873 | 583 | **−69%** |

Per session, from 26 November, split at the moment of install:

| Per session | Before (28) | After (17) |
| --- | --- | --- |
| Peak context | 266k | 180k |
| Sessions over 400k context | 18% | 0% |
| Tokens sent, main session | 30.2M | 11.9M |
| Subagent turns | 569 | 190 |
| Tokens sent, subagents | 109M | 24.6M |

**Caveats:**
- About one day of data is a small sample.
- Commit counts include retried commits.
- Some of the "after" sessions were still running, so their per-session figures are low.

These numbers will be updated after a full week.

## What's inside

| Part | Kind | What it does |
| --- | --- | --- |
| `setup` | skill | Turns compaction off, sets the handover limit and the status line, reviews costly plugins, then runs `build-glossary` and `enforce` in the current repo |
| `wrap-up` | skill | Lets subagents finish, stops what the session started, closes resolved issues, removes merged worktrees, writes the handover |
| `coding-standards` | skill | Find the reference, name it, test first, decision records, a standards report |
| `ui-standards` | skill | Library parts first, one token file, look at each screen before calling it done |
| `build-glossary` | skill | Gives each product concept one word, so code and copy use the same word |
| `enforce` | skill | Lists every written rule, finds what already holds it, and adds a type, lint rule, test, hook or CI step for the rest, each proven by a case that fails |
| `standards-reviewer` | agent | Opus at medium effort. Reviews each task's diff, then the branch before the PR. Checks the spec first, then quality, and does at most two rounds |
| skill gate | hook | Refuses a write to a code file until the agent making it has loaded `coding-standards`. It covers Edit, Write, NotebookEdit and Bash writes (`>`, `>>`, `tee`, `sed -i`, `perl -i`, heredocs into a file, the destination of `cp`, `mv` and `install`, also inside `bash -c`). It does not see writes by `awk`, `dd`, `python -c`, `eval`, `patch` or `git apply`, a `tee` or `sed` run through `xargs`, a file name with escaped spaces or a trailing `)` or `;`, a `..` that climbs out of an exempt path, `cp -- …`, an `sh -c` run through `ssh` or `docker exec`, or `$'…'` quoting. The gates nudge a cooperative agent; they are not a security boundary. A UI file (`.tsx`, `.jsx`, `.css`, `.scss`, `.vue`, `.svelte`, `.html`) also needs the UI skills |
| reviewer gate | hook | Refuses a code review dispatched to any subagent type but `standards-reviewer`, whichever skill or plugin sends it. A review is what the description or the prompt's opening asks for; self-reviews and fixing findings are not reviews. Read-only agents (Explore, Plan, claude-code-guide, web-fetch) may still review docs or a spec |
| subagent standards | hook | Tells every new subagent, except `standards-reviewer`, to load the standards skills before it writes code |
| wrap-up gate | hook | When a session that merged a PR goes to stop before `wrap-up` ran, holds the stop once and asks for it |
| handover check | hook | On your next message after the context passes the limit, tells the session to wrap up and stop |
| status line | script | Shows the context size against the limit |
| `rules.md` | rules | Loaded at session start: the started list, the questions file, subagent and review rules |

## Install

```
claude plugin marketplace add agoluoglu/lean-sessions
claude plugin install lean-sessions@lean-sessions
```

Then start a new session and run:

```
/lean-sessions:setup
```

A plugin can't change your settings by itself, so setup does it with your consent: it turns compaction off, sets the handover limit and the status line, and reviews which plugins cost the most tokens. It then runs `build-glossary` and `enforce` in the current repo.

**In each other repo you work in**, run these once:

```
/lean-sessions:build-glossary
/lean-sessions:enforce
```

`build-glossary` gives the repo's product concepts one word each. `enforce` turns the repo's written rules into checks, so they hold without a session remembering them. Run `enforce` again whenever you add a rule.

## Settings

- `CLAUDE_HANDOVER_TOKENS` (in `env` in settings): the context size at which a session wraps up. The default is 250000.
- `LEAN_SESSIONS_UI_SKILLS`: a comma-separated list of the skills a UI edit needs, replacing the default `lean-sessions:ui-standards`. Set it in a repo's `.claude/settings.json` when the repo has its own design-system skill, for example `"lean-sessions:ui-standards,my-design-system"`.
- `LEAN_SESSIONS_REVIEWERS`: a comma-separated list of extra subagent types the reviewer gate lets review code, for example `"my-plugin:security-reviewer"`.
- `LEAN_SESSIONS_GATES=off`: turns the skill, reviewer and wrap-up gates off. The subagent reminder still runs.
- A repo's own CLAUDE.md wins over these rules where they differ.

## Measuring it

Run `scripts/usage-report.sh 7` before and after installing. It reads your local transcripts and prints sessions, turns and tokens for main sessions and for subagents. It makes no model calls.

To compare fairly, compare windows of the same length and divide by the work done in each, for example tokens per commit.

## Contributing

Issues and pull requests are welcome. Run the hook tests before a PR:

```
tests/gates.test.sh
```

Requirements: `jq`, plus `gh` for closing issues.

## License

[MIT](LICENSE)
