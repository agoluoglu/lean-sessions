---
name: build-glossary
description: Use when a repo has no glossary of its product words (no docs/glossary.md and no word list in its CLAUDE.md), when coding-standards asks for one, or when the user asks to build, check or extend a repo's glossary. Builds docs/glossary.md with the user, one word per concept.
---

# Build a glossary

A glossary gives each product concept one word, used in code, interface copy, tests and the database. A synonym means two names for one thing. The `lean-sessions:coding-standards` skill reads this glossary in step 2 of its loop.

## 1. Gather

Read the repo's own words, in this order, and stop reading a source once it repeats what you have:

- CLAUDE.md, AGENTS.md, README and the docs folder (an existing word list there is the seed);
- the database schema: table and column names;
- domain types and Zod schemas;
- route and feature folder names;
- interface copy: page titles, buttons, empty states.

Note each candidate word with where it appears. Wherever one concept has two or more names (for example `posting`, `job description` and `role`), record a **conflict**, with every name and where each is used.

## 2. Ask

- Put every conflict and every unclear word in the session's questions file (see the lean-sessions rules), one entry each. Each entry gives the names in use and where they appear, plus your recommended word and the reason for it.
- Group the entries by area so the user can answer them in one pass. Never ask them in chat as a list.
- Words with one clear name and no conflict need no question.

## 3. Write

Write `docs/glossary.md`, grouped by area, one table per area:

```
| Word | Meaning | Not |
| ---- | ------- | --- |
| role | What a studio hires for; its text is its description | posting, job description, JD |
```

- **Word:** the chosen word, as code and copy use it.
- **Meaning:** one or two sentences a new engineer could act on.
- **Not:** the synonyms that must not be used.
- Where code and copy deliberately differ (for example, code says `candidate` and copy says "talent"), write both in the row and say which side uses which.

Then add one line to the repo's CLAUDE.md, where it lists its documents, pointing to `docs/glossary.md`. If CLAUDE.md already has a word list, move it into the glossary and leave the pointer.

The glossary is a repo document, so it goes through the repo's normal branch and PR rules.

## 4. Keep it current

When `lean-sessions:coding-standards` meets a product word that is not in the glossary, it adds the row and names it in the standards report. A conflict found later goes to the questions file, never straight into code.
