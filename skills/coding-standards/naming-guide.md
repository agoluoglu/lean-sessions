# Naming guide

Names are decided at design time, not when the code is typed. A design or plan carries a names table: every new file, function, type, component, prop, setting, stored value and route, its name, and the rule below it follows. An implementer uses the table and reports a gap; it never invents a name.

Casing that lint usually enforces is marked ✓lint; the rest is on you.

## Grammar and prefixes

Variables are **nouns** and name data. Functions are **verbs** or verb phrases and name an action: `fetchUserData`, not `userData`.

A prefix is a contract about what comes back:

| Prefix               | Contract                                                         |
| -------------------- | ---------------------------------------------------------------- |
| `is` / `has` / `can` | Returns a boolean. Always. `isValid`, `hasAccess`, `canScroll`   |
| `get`                | Retrieves or computes an existing, non-null value. `getUserById` |
| `find`               | Searches; **may** return null or empty. `findActiveSession`      |
| `set`                | Assigns a value; usually returns nothing. `setTheme`             |
| `fetch`              | Crosses the network or calls an external API. `fetchPaymentStatus` |
| `handle` / `on`      | Responds to an event. `handleClick`, `onSubmit`                  |

The `get` / `find` distinction tells a caller whether a null check is needed. Do not blur it.

## Rules

- **One word per concept.** One verb per kind of operation across the codebase, and one product word per concept (the glossary).
- **No "and" in a name.** `validateAndSaveUser` is two functions: `validateUser`, then `saveUser`.
- **A name states a fact, never a hope.** If a name would overstate what the code may do, change the name.
- **Name what it returns, not the machinery inside it.**
- **One function, one answer.** A function returning two unrelated things is two functions sharing a query.
- **Specific, not long.** Keep every word that tells this thing apart from its neighbours, and no word that doesn't.
  - Too vague: a bare `record`, `data`, `item` or `holders` makes the reader ask "which?" or "who?".
  - Too long: drop words that repeat the type or that the context already says ([Long Names Are Long](https://journal.stuffwithstuff.com/2016/06/16/long-names-are-long/)). In TypeScript the module is not visible at the call site, so the name must still stand alone there.
  - Scope sets length: a function called from many places gets a short plain name; a private helper can afford a longer one.
- **The code's word, not the copy's.** Use the word the code already uses for a concept, even where the interface says something else, and record both in the glossary.
- **Old house styles:** when the repo names this skill or `clean-code` as the source of truth, functions you write or rewrite follow this guide; names you only read stay as they are. Otherwise the repo's convention wins.

## Code identifiers (TypeScript)

| Kind                     | Pattern                                                                | Example                                                    | Reference                                                                      |
| ------------------------ | ---------------------------------------------------------------------- | ---------------------------------------------------------- | ------------------------------------------------------------------------------ |
| Variables, parameters    | camelCase noun ✓lint                                                   | `orderCount`, `publicationDate`                            | [Google TS](https://google.github.io/styleguide/tsguide.html#naming)           |
| Functions                | camelCase, starts with a verb                                          | `calculateDeadline`, `fetchOrders`, `parseEnvironment`     | Google TS                                                                      |
| Booleans                 | `is`/`has`/`can`/`should`/`was`/`will`/`did` + adjective or noun ✓lint | `isArchived`, `hasDeadline`                                | Google TS                                                                      |
| Module constants         | UPPER_CASE ✓lint                                                       | `MAX_RETRIES`                                              | Google TS                                                                      |
| Types and interfaces     | PascalCase noun, no `I` prefix ✓lint                                   | `Order`, `ShippingAddress`                                 | Google TS                                                                      |
| Union of literal options | PascalCase type + UPPER_CASE list                                      | `type Currency`, `CURRENCIES`                              | Google TS                                                                      |
| Zod schemas              | `<thing>Schema`; the inferred type takes the plain name                | `orderSchema`, `type Order = z.infer<typeof orderSchema>`  | [Zod](https://zod.dev) (the suffix keeps value and type from shadowing)        |
| IDs                      | `<Thing>Id`, branded with Zod `.brand()`                               | `OrderId`, `orderIdSchema`                                 | [Zod branded types](https://zod.dev/api#branded-types)                         |
| Periods                  | ISO 8601 duration strings                                              | `P2Y`, `P3M`                                               | [Temporal](https://tc39.es/proposal-temporal/docs/)                            |
| Errors                   | `<What>Error` class, message says what to do next                      | `SourceUnavailableError`                                   | Google TS                                                                      |

## React and Next.js

| Kind                   | Pattern                                               | Example                                       | Reference                                                                                                |
| ---------------------- | ----------------------------------------------------- | --------------------------------------------- | -------------------------------------------------------------------------------------------------------- |
| Component              | PascalCase function, one per file, file in kebab-case | `OrderSummary` in `order-summary.tsx`         | [react.dev](https://react.dev/learn/your-first-component)                                                |
| Props type             | `<Component>Props`                                    | `OrderSummaryProps`                           | react.dev                                                                                                |
| Hook                   | `use` + what it gives, file `use-<name>.ts`           | `useOrderFilters` in `use-order-filters.ts`   | [react.dev: custom hooks](https://react.dev/learn/reusing-logic-with-custom-hooks)                       |
| Event handler prop     | `on` + event or intent                                | `onApprove`, `onPinChange`                    | [react.dev: events](https://react.dev/learn/responding-to-events#naming-event-handler-props)             |
| Event handler function | `handle` + the same                                   | `handleApprove`                               | react.dev                                                                                                |
| Server action          | verb + object                                         | `approveOrder`                                | [Next.js server actions](https://nextjs.org/docs/app/getting-started/updating-data)                      |
| Route folders          | kebab-case; dynamic segments camelCase                | `orders/[orderId]`                            | [Next.js project structure](https://nextjs.org/docs/app/getting-started/project-structure)               |
| Feature folders        | the product area, kebab-case                          | `features/billing`                            | [Bulletproof React](https://github.com/alan2207/bulletproof-react/blob/master/docs/project-structure.md) |

## Files and folders

- kebab-case; the name says what the file holds: `deadline-rules.ts`, not `helpers.ts`, `utils.ts`, `misc.ts` or `common.ts`.
- Tests sit next to the code: `deadline-rules.test.ts`.
- No barrel files or re-exports unless the repo uses them.

## Tests

- `describe` names the unit (function, component or module); `it` states one behaviour as a plain sentence in the present tense: `it("throws when the publication date is invalid")`. [Vitest](https://vitest.dev/guide/)
- Query the screen the way a person would (`getByRole`, `getByLabelText`), not by class or test ID. [Testing Library](https://testing-library.com/docs/guiding-principles)
- Fixtures are recorded responses, stripped of personal data, named after what they show.

## Database (Postgres)

| Kind         | Pattern                                        | Example                   | Reference                                                    |
| ------------ | ---------------------------------------------- | ------------------------- | ------------------------------------------------------------ |
| Tables       | plural, snake_case                             | `orders`, `order_items`   | [Postgres schema rules](https://postgres.ai/rules/db-design) |
| Columns      | singular, snake_case                           | `publication_date`        | same                                                         |
| Foreign keys | `<singular table>_id`                          | `order_id`                | same                                                         |
| Timestamps   | `created_at`, `updated_at`, type `timestamptz` |                           | same                                                         |
| Booleans     | `is_`/`has_` prefix                            | `is_pinned`               | same                                                         |
| Migrations   | `<sequence or timestamp>_<verb_object>.sql`    | `0042_create_orders.sql`  | the migration tool's docs                                    |

Generated types keep the database names; map to camelCase at the query layer so the rest of the code stays camelCase.

## Settings and events

- Environment variables: UPPER_SNAKE_CASE; `NEXT_PUBLIC_` only for values safe in the browser. Every key goes in the repo's example env file.
- Analytics events: follow the vendor's naming guide (PostHog: `category:object_action`, lowercase snake_case, action from its verb list).
- Commits and branches: the repo's CLAUDE.md decides.

## Glossary

Product words come from the repo's glossary (`docs/glossary.md`, or the word list its CLAUDE.md names). No glossary yet: run `lean-sessions:build-glossary`. A synonym means two names for one thing.
