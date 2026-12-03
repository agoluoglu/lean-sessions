---
name: setup
description: Use once after installing lean-sessions, or when the user asks to set it up, change the handover limit, or turn compaction back on. Applies the settings a plugin cannot set by itself - compaction off, the handover limit, the status line - reviews which plugins to turn off, then runs build-glossary and enforce in the current repo.
---

# Set up lean-sessions

A plugin cannot change the user's settings, so this skill does it once, with the user's consent. Show the user the change first, back up `~/.claude/settings.json`, then apply it with `jq`, and check that the file still parses.

1. **Compaction off:** set `"autoCompactEnabled": false` and `"idleCompaction": false`.
2. **Handover limit:** set `env.CLAUDE_HANDOVER_TOKENS`. The default is `"250000"`: every turn re-sends the whole context, so cost climbs with it. Ask whether the user wants a different number.
3. **Status line:**
   - Copy `${CLAUDE_PLUGIN_ROOT}/scripts/statusline.sh` and `context-tokens.sh` to `~/.claude/lean-sessions/`. The plugin's own path changes with each version, so the status line points at the copy.
   - Set `"statusLine": {"type": "command", "command": "~/.claude/lean-sessions/statusline.sh"}`.
   - If a status line is already set, ask before replacing it.
4. **Plugins:**
   - Every enabled plugin's skill list is loaded into every session and every subagent.
   - Run `claude plugin details <name>` for each enabled plugin to read its projected token cost.
   - Put the heaviest ones the user rarely uses in the questions file, as one entry with a recommendation each. Turn off only the ones the user names.
   - A session that needs a plugin that is off turns it on and hands over; the plugin loads in the next session.
5. **Old copies:** if the user has their own copies of these rules in `~/.claude/CLAUDE.md`, or skills or agents with the same names in `~/.claude/`, offer to remove them so nothing loads twice.

6. **This repo:** the steps above change the user's settings once. These two work on a repo, so run them in each repo the user works in, starting with the current one:
   - no glossary (`docs/glossary.md`, or a word list in CLAUDE.md): run `lean-sessions:build-glossary`;
   - then run `lean-sessions:enforce`, so the repo's written rules get checks.

   Both change the repo, so they go through its branch and PR rules. Tell the user to run `/lean-sessions:build-glossary` and `/lean-sessions:enforce` once in each other repo.

To undo: restore the backup, or set `autoCompactEnabled` back to true.
