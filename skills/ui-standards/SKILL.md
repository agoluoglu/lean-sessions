---
name: ui-standards
description: Use when building, changing or reviewing any UI in any repo - before adding a component, block or screen, choosing a library part, theming a vendor component, or calling a screen done.
---

# UI standards

Prefer library parts over our own, and every visual value adjustable from one file. Follow these rules in order, with `lean-sessions:coding-standards` for naming, tests and the report.

**Precedence:** a repo's own design-system skill and docs win. For which design skill fits the stage of the work, use the repo's or your installed design skills.

## 1. Library first, in this order

Before you build any UI part, look for it, and take the first one that fits:

1. A component from the repo's design system, if it has one.
2. A shadcn component (https://ui.shadcn.com/docs/components).
3. A shadcn block (https://ui.shadcn.com/blocks).
4. A component from a registry in shadcn's directory, such as ReUI, installed with the shadcn CLI.
5. A vendor's prebuilt component for its own feature: Clerk for sign-in and accounts, TanStack Table for large lists.
6. Our own component, last. Compose it from the parts above, and give the reason in the pull request.

A new library needs a decision record.

## 2. Where parts land

- Vendor and shadcn primitives go where the repo keeps them (its CLAUDE.md or ARCHITECTURE.md says). Do not edit them: compose them.
- A block is a starting point: change its composition and content (which parts, which items, which words), never its styling.

## 3. Styling comes from one file

- Every colour, font, size, spacing and radius is a variable in the repo's one token file. Code uses only the semantic classes it defines (`bg-primary`, `text-muted-foreground`, `rounded-lg`).
- No hard-coded values: bracketed state variants are fine (`data-[state=open]:`, `[&>svg]:`); bracketed values are not (`p-[13px]`).
- Theme a vendor's components through those same variables, for example Clerk's `shadcn` theme. Never put values in a vendor's appearance settings.

### Features compose, parts style

Spacing, type, borders, dividers and font weight belong to components, never to the screens that use them. Otherwise two lists of the same kind end up with different gaps, dividers and type, because each screen chose its own.

- A feature or screen file passes content and props, and nothing visual. It does not write `gap-*`, `p-*`/`m-*`, `space-*`, text size or type classes, `font-*` weights, `border-*` or `divide-*`.
- A repeated shape gets a part with slots, written once. A list row, for example, is `ListRow` with lead, title, meta and trail slots. When no part fits, add one, or add a variant to an existing part. Never style the feature in place.
- Layout across a page (columns, a stack of sections) comes from frame and section parts too.
- Enforce it with a ratchet. A lint counts these classes in each feature file, the counts on the day it lands are committed as a ceiling, and a count may only go down. New code adds none, and each file a change touches comes down. Add the lint with `enforce`.

## 4. Words on screen

- On-screen words come from the repo's glossary. Copy states facts; it does not describe the screen.

## 5. Done means seen

- Look at the rendered screen in a screenshot, in light mode and dark mode, at desktop width and at 375 px.
- Keep each library's accessibility defaults: labels, focus, keyboard use.
- Say in the report which screens you saw, and list any you could not see.

## 6. Clerk components

- **Theme.** Clerk's `shadcn` theme reads the token file. Never put values (colours, sizes, fonts) in `appearance`, neither in `variables` nor in `elements`.
- **Classes on Clerk's parts.** `appearance.elements` may add classes for layout or state. To find a part's name, look at the rendered page: Clerk gives each part a `cl-<name>` class, and `<name>` is the key in `elements`.
- **Inside a collapsible sidebar.** Clerk's components can't tell the sidebar has collapsed; hide their text parts with the sidebar's collapsed variant, then look at it collapsed, expanded and as the mobile sheet.
