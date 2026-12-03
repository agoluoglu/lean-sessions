---
name: coding-standards
description: Use when writing, naming, structuring or reviewing code in any repo - before creating files, folders, functions, components, hooks, schemas, tables, analytics events or tests; when changing a dependency, config or tooling; and before reporting work as done.
---

# Coding standards

Lint, types and hooks enforce most rules; where a repo lacks them, `lean-sessions:enforce` adds them. This skill covers what tools can't check: following an established reference, choosing names, recording decisions, and reporting honestly. Be strict about all four.

**Precedence:** the repo's CLAUDE.md and its own skills win over this one. This skill fills the gaps.

## The loop, for every change

1. **Find the reference.** For each new _kind_ of thing you add, look up how the reference for that topic (table below) does it, and follow it. A new kind of thing is any of these: a folder, a file type, a naming pattern, a library, a config setting, a test setup. When the repo already has the same kind of thing, that existing file is the reference: name its path. Write down one line per choice; it goes in the report.
2. **Name it** with [naming-guide.md](naming-guide.md): the casing, the prefix contracts, the patterns per kind of identifier, and the repo's glossary. Use the glossary word, never a synonym.
   - The glossary is `docs/glossary.md`, or the word list the repo's CLAUDE.md points to. If the repo has neither, run the `lean-sessions:build-glossary` skill before naming anything.
   - A product word the glossary lacks: add its row, and say so in the report.
3. **Test first**: the test, watched failing for the expected reason, then the code.
4. **Write a decision record** in the repo's decisions document or folder (follow its template, with a References section) when the change does any of these:
   - adds, removes or upgrades a dependency across a major version;
   - changes any config: lint, TypeScript, test runner, build, framework, formatter, git hooks, CI;
   - adds a package, app or top-level folder;
   - introduces a naming pattern or convention that `naming-guide.md` doesn't list (also add it to the guide);
   - picks between two credible approaches.

   None of these applies: no record, and the report says so. A repo with no decisions document: ask once, in the questions file, where records go.

5. **Run the repo's checks** (typecheck, lint, the tests the change affects, as its CLAUDE.md or README names them) and read the output.
6. **Report** with this exact block, every field filled:

```
Standards report
- Changed: <every file created or changed>
- References: <choice> → <reference link, or "existing: <path>"> (one line per choice)
- Glossary: <rows added> | none
- Decision records: <path(s)> | none (no trigger applies)
- Tests first: <which tests, and how each failed before the code existed>
- Check: <command> → <exit code and summary>
- Not verified: <what you could not run or confirm> | none
```

## References, by topic

| Topic                                   | Reference                                                                                                                                                   |
| --------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------- |
| TypeScript names and style              | [Google TypeScript Style Guide](https://google.github.io/styleguide/tsguide.html#naming)                                                                    |
| React components, hooks, event handlers | [react.dev: custom hooks](https://react.dev/learn/reusing-logic-with-custom-hooks), [responding to events](https://react.dev/learn/responding-to-events)    |
| Routes, layouts, server actions         | [Next.js App Router docs](https://nextjs.org/docs/app/getting-started/project-structure); the installed version's docs in `node_modules/next/dist/docs/` win |
| Feature folders and import direction    | [Bulletproof React](https://github.com/alan2207/bulletproof-react/blob/master/docs/project-structure.md)                                                    |
| UI components and theming               | [shadcn/ui docs](https://ui.shadcn.com/docs); process: the `lean-sessions:ui-standards` skill                                                                             |
| Database schema and migrations          | [Postgres schema design rules](https://postgres.ai/rules/db-design); the migration tool's own docs (Supabase, Drizzle)                                     |
| Validation                              | [Zod docs](https://zod.dev)                                                                                                                                 |
| Tests                                   | [Vitest guide](https://vitest.dev/guide/), [Testing Library guiding principles](https://testing-library.com/docs/guiding-principles)                        |
| Analytics events                        | the analytics vendor's own naming guide                                                                                                                     |
| Commits and branches                    | the repo's CLAUDE.md; otherwise [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/)                                                      |
| Decision records                        | [Michael Nygard, ADRs](https://cognitect.com/blog/2011/11/15/documenting-architecture-decisions)                                                            |
| Product words                           | the repo's glossary (`lean-sessions:build-glossary`)                                                                                                                      |

A topic missing from the table: pick the library's or framework's own documentation, then a widely used product that solves the same problem, and add the row.

## Common mistakes

| What happens                                                                          | What to do instead                                                                                                                                  |
| ------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------- |
| Following only the repo's existing conventions when adding a new kind of thing        | Step 1: look up the reference, then follow it; the repo is the reference only when it already has the same kind of thing                            |
| Changing a test or build config to make something work, with no record                | It's a config change: decision record, step 4                                                                                                       |
| Coding a legal or business rule (a deadline, a price, a limit) from the task text alone | Find its source, cite it in a comment next to the value, and test the edge cases; if no source exists, list it under "Not verified" and ask        |
| Inventing a word for a product concept                                                | Use the glossary word; a missing one is added to the glossary, not coined in code                                                                   |
| Writing a list or value someone will tune as a constant                               | Make it data (a table or a setting) passed to the code as an input. Constants are only for vocabulary the code branches on                          |
| Relaxing a lint rule or test to get green                                             | Fix the code; a rule changes only through a decision record                                                                                         |
| "Check passes" without the output                                                     | Run it, read it, quote the result in the report                                                                                                     |
