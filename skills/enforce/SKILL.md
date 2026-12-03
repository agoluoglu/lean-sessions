---
name: enforce
description: Use when setting up a repo's checks, when asked which of a repo's rules a machine enforces, or after a rule is added to its CLAUDE.md, docs or a standards skill. Turns each written rule into a type, lint rule, test, hook or CI step, each proven by a case that fails, and lists the rules no tool can hold.
---

# Enforce the rules in code

A rule that is only written down gets skipped. `lean-sessions:coding-standards` assumes lint, types and hooks hold most rules. This skill makes that true for a repo: it finds every written rule, checks what already enforces it, and adds a check for the rest.

**Scope:** run it on the whole repo once, then on each rule as it is added. A repo's own CLAUDE.md wins over this skill.

## 1. List the rules

Read each source and write one row per rule: the rule, and where it is written (file and line).

- the repo's CLAUDE.md or AGENTS.md, and every document it names (design system, glossary, decisions);
- `lean-sessions:coding-standards`, its `naming-guide.md`, and `lean-sessions:ui-standards`;
- the plugin's `rules.md`; its hooks already hold the skill-loading and wrap-up rules, so mark those held;
- the repo's own skills in `.claude/skills/`.

A rule written in two places is one row with both sources.

## 2. Find what already holds each rule

Read the repo's checks before adding any:

- `package.json` scripts (or the Makefile, `pyproject.toml`, `Cargo.toml`);
- the lint config, the formatter config, `tsconfig.json` strict flags;
- tests that read the source tree (names like `lint-*.test.ts`) and their fixture folder;
- git hooks: `.husky/`, `lefthook.yml`, `.pre-commit-config.yaml`;
- CI workflows: `.github/workflows/`;
- Claude Code hooks in `.claude/settings.json`.

Mark each row **held** (name the check), **partly held** (say what slips through), or **prose only**.

## 3. Pick a check for each rule

Use the first mechanism on this list that can hold the rule:

1. **The type system:** a strict compiler flag, a branded type, a schema parse at the boundary.
2. **A lint rule the linter already ships**, configured: `no-restricted-imports`, `no-restricted-syntax`, `@typescript-eslint/naming-convention`, `max-depth`.
3. **The formatter**, run with `--check`.
4. **A test that reads the tree**, for what lint can't express: file layout, a value outside its token file, a document link, a stamp on every stored row.
5. **A git or CI step** for what happens outside the code: commit messages, secrets, the lockfile.
6. **A Claude Code hook**, only when the rule is about how a session works, not what the code says.

These common rules map to these checks:

| Rule | Check |
| ---- | ----- |
| Casing; a boolean variable starts with `is`/`has`/`can` | `@typescript-eslint/naming-convention`; the boolean part uses `types: ['boolean']` and needs type information (`parserOptions.projectService`) |
| A function named `is`/`has`/`can` returns a boolean | a typed tree test, or prose only: the lint rule checks the other direction |
| Import direction, feature boundaries | `no-restricted-imports` per folder, or `eslint-plugin-boundaries` |
| No barrel files, no re-exports | `no-restricted-syntax` on `ExportAllDeclaration` and re-exporting `ExportNamedDeclaration` |
| Nesting depth | `max-depth`, `max-nested-callbacks` |
| No hardcoded colour, size or font | a tree test that finds literals outside the token file; Tailwind arbitrary values with `no-restricted-syntax` |
| No `any`, no unchecked cast | `@typescript-eslint/no-explicit-any`, `no-unsafe-*`, `consistent-type-assertions` |
| Validate input at the boundary | a tree test: every route handler and server action calls a schema parse |
| No person's data in logs or errors | `no-console`, with the repo's own logger as the one allowed way to log; `no-restricted-syntax` on passing an error object to it. Which fields name a person is for the reviewer |
| Formatting | `prettier --check` in the lint script |
| Unit tests beside their source | a tree test that pairs each source file with a test file |
| Commit subject, branch name | a `commit-msg` hook, and the same check in CI |
| No secrets committed | `gitleaks` in the pre-commit hook and in CI |

Adding a dependency (a lint plugin, `gitleaks`, `husky` or `lefthook`, `lint-staged`), adding CI, or using paid CI minutes is the user's choice. Put it in the questions file with a recommendation, and keep working on the rest.

**Leave it in prose** when only judgement can tell: whether a comment explains why, whether a name states a fact, whether a design reads well. List these rules in the report for the `lean-sessions:standards-reviewer`.

## 4. Prove each check fires

A check that has never failed can't be told apart from one that matches nothing.

- For each new check, add a case that breaks the rule. Put it in the repo's fixture folder, or in `tests/lint-cases/<rule>.<ext>` if there is none.
- Exclude that folder from the repo's own lint run, or the cases fail it.
- Add a test that runs the check with the repo's real config against that case and asserts the exact rule reports it. For ESLint, pass `ignore: false` (or call `lintText` with a `filePath`) so the excluded case is still linted. A copy of the config only proves that the copy works.
- A tree test takes its root folder as a parameter, so its test can point it at the cases.
- Watch the test fail before you add the check, and pass after.

## 5. Run each new check on the whole tree

- **Fixes that keep the diff under the reviewer's size limit (300 lines, unless the repo sets another):** fix them in this work.
- **More than that:** put the count and a recommendation in the questions file. Offer two choices: fix them now, or keep an allow list of today's violations that may only shrink, with a test that fails when the list grows.
- Never turn a rule off, lower it to a warning, or add an ignore comment to get green.

## 6. Wire the checks in

- One command runs every check (the repo's `lint` and `test`, or a `check` script that calls them). Name it in CLAUDE.md, where the repo says what to run before a PR.
- The pre-commit hook runs only the fast checks, on staged files.
- CI runs everything, if the repo has CI.
- In CLAUDE.md, add the name of the check after each rule it now holds, for example "Never hardcode a colour (`tests/lint-tokens.test.ts`)". Keep the rule's own words.
- A rule that comes from a plugin skill has no line in the repo to annotate. List it with its check under a "Checks" heading in CLAUDE.md.
- Write a decision record for each config change (`lean-sessions:coding-standards`, step 4).

## 7. Report

```
Enforce report
- Rules found: <n>, from <sources>
- Held before: <n> (<check per rule>)
- Added: <rule> → <check> → <failing case path> (one line each)
- Violations: <n> fixed | <n> on an allow list that may only shrink (<path>)
- Prose only: <rule> → <why no tool can hold it> (one line each)
- Waiting on the user: <question numbers> | none
- Decision records: <path(s)> | none
- Check: <command> → <exit code and summary>
- Not verified: <what you could not run or confirm> | none
```
