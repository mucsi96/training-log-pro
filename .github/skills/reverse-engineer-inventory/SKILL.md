---
name: reverse-engineer-inventory
description: Build or refresh the feature inventory (to-do list) used to reverse engineer the existing application into OpenSpec specs, ordered as an agile, incremental from-scratch build plan of small releasable slices. Use when the user asks to "inventory features", "list all features for reverse engineering", "create the reverse engineering to-do list", or "refresh the feature inventory". Temporary skill - delete once every feature is specified.
allowed-tools: Bash(openspec:*)
license: MIT
metadata:
  temporary: true
---

Create (or refresh) `openspec/reverse-engineering/FEATURES.md`: a checklist of every user-observable behavior of this application, cut into **small increments ordered like an agile from-scratch build**. A separate skill, `reverse-engineer-feature`, later picks items from this list one at a time, top to bottom, and turns each into an OpenSpec change.

**Goal of the whole effort**: the specs in `openspec/specs/` must eventually describe the application so completely that it could be rebuilt from scratch on any stack and still pass an equivalent behavioral test suite. So the inventory is about *behavior*, not about code structure.

**Guiding picture**: imagine a team rebuilding this app from an empty repository. They start with the thinnest end-to-end slice that can be released (a "walking skeleton"), ship it, and then add one small, user-visible feature per release until the app matches today's behavior. The inventory is that release plan. Every item, applied in order on top of the items before it, must leave a working, releasable application.

**Testing principles (non-negotiable)**: the rebuild follows the **testing trophy** and **TDD**.
- Every increment MUST be verifiable through the **UI**: its acceptance criteria are written first as failing end-to-end tests that drive the browser like a user (role/label/text selectors), then made to pass. An increment with no UI-observable outcome is not an increment.
- The bulk of confidence comes from these UI-driven integration/E2E tests running against the real stack (with mock external services); static checks (types, lint) are the base; unit tests are rare and never the acceptance criterion.
- Behavior triggered outside the browser (background jobs, device/plugin APIs, external callbacks, startup cleanup) is still accepted through the UI: arrange via the external actor (mock server, device API call, scheduler), then **assert what the user sees** (e.g. a KOReader sync makes the book appear on the dashboard; the daily sync makes today's weight appear). API-level or database-level assertions are allowed only as *supplementary* checks inside an item that also has a UI acceptance test - never as an item's only test.
- Deliverables with their own UI (e.g. the KOReader plugin) are never skipped: they are accepted by running the real host application (e.g. KOReader) with the deliverable installed, driving its UI, and asserting in that UI and/or in the web app.
- Purely non-functional or operational concerns with no UI outcome (HTTP caching headers, deployment, storage layout) are folded into the increment whose UI acceptance test exercises them, as constraints with supplementary checks, or marked `[-]` with the reason "not UI-testable".

**Boundary**: This skill only writes `openspec/reverse-engineering/FEATURES.md`. Do not create changes, specs or edit source code.

---

## Steps

1. **Check current state**
   - Run `openspec list --specs` to see capabilities already specified.
   - If `openspec/reverse-engineering/FEATURES.md` exists, read it. You are *refreshing*: keep every existing item, its ID, its status marker and its notes. Only add missing increments, and flag (do not delete) items that no longer exist in code with `(obsolete?)`.
   - Exception: if the existing file is not in the incremental format below (e.g. one item per whole capability) and has no item beyond `[ ]`, ask the user whether to rebuild it from scratch.

2. **Survey the application** (be thorough; use the explore subagent in parallel for big areas if available)
   - Read `README.md`, `AGENTS.md`, `docs/`, `TODO.md` for the product overview.
   - **Tests first** - E2E tests (`test/tests/**`) are the best catalogue of user-visible behavior. List every spec file and its `test(...)` / `describe(...)` titles. Each test title is a candidate increment or part of one.
   - Client routes, pages, dialogs and main components (`client/src/**`).
   - Server REST controllers / endpoints, scheduled jobs, background workers, startup behavior, external integrations (`server/src/**`).
   - Database schema / migrations (persisted data the features depend on).
   - Other deliverables in the repo (e.g. `koreader-plugin/`, `mock_*_server/`, `scripts/`, deploy configuration) - decide whether each is product behavior (include) or pure tooling/test infrastructure (include only if a rebuild must reproduce it).
   - Cross-cutting concerns: authentication/authorization, error handling, configuration/env vars, health checks, observability, caching, responsive/mobile behavior, accessibility.
   - Build a dependency map: for each behavior, what must already exist for it to be usable (data source, page, settings, other features).

3. **Cut into small increments**
   - One item = one increment = one future OpenSpec change. It either **creates** a capability or **extends** a capability created by an earlier item.
   - Capability paths are durable kebab-case names of behavior (e.g. `weight-tracking`, `reading-library`), not implementation (`WeightController`) and not work (`add-weight`). The same capability path appears in several items as it grows.
   - **Size**: small. Typically 1-5 requirements, a handful of scenarios, roughly 1-4 E2E tests' worth of behavior. Buildable and reviewable in one short session. When in doubt, split.
   - **Vertical**: each increment delivers something a user (or an integrated device/external system) can observe end to end - UI + API + persistence together. Never cut horizontally ("database for X", "API for X", "UI for X").
   - **Releasable**: after applying the increment the app still works and is shippable. No item may depend on a later item.
   - **Simplest first**: the first increment of a capability is its minimal useful form (e.g. "show today's weight"). Refinements come as later, separate items: period selection, diffs, charts, empty/edge states, validation, editing/removal, settings, mobile tweaks, performance/robustness (e.g. concurrency, cleanup jobs).
   - **UI-testable**: every increment states its UI acceptance tests - what a user does and sees in the browser. Prefer existing E2E test titles; where today's tests only check the API/database (or nothing), describe the missing UI acceptance test as `(to write) "<title>"`. If no UI-visible outcome can be found, merge the behavior into an item that has one or mark it `[-]` (not UI-testable).
   - Edge cases and error handling that tests cover belong to an increment - either together with the happy path when tiny, or as their own follow-up item.
   - Cross-cutting concerns (auth, caching, scheduled jobs, mobile layout) are introduced at the point a real release would need them, not all up front - except for what the walking skeleton needs.
   - If a capability already exists fully in `openspec/specs/`, mark its items `[x]`.

4. **Order as a release plan**
   - Item 1 is the **walking skeleton**: the smallest deployable app (e.g. authenticated empty dashboard served correctly) proving build, deploy and auth end to end.
   - Then the first piece of real user value, then grow outward. Prefer orders where each release is meaningfully more useful than the last; deliver a whole thin capability before polishing others.
   - Respect the dependency map: data sources before the views that show them, settings before features that read them (or start with a hard-coded default and add the setting later as its own increment - this is often the more agile order).
   - Interleave areas when that is what a real team would do; do not batch all polish at the end, and do not finish one area to perfection before starting the next if the next is more valuable.
   - Group items under milestone headings (`## M1 - Walking skeleton`, `## M2 - ...`) describing what the user can do after that milestone.

5. **Write `openspec/reverse-engineering/FEATURES.md`** using exactly this format:

   ```markdown
   # Feature Inventory (reverse engineering to-do)

   Temporary file. An incremental, from-scratch release plan: each item is one small,
   releasable increment that creates or extends an OpenSpec capability under `openspec/specs/`.
   Process items one at a time, top to bottom, with the `reverse-engineer-feature` skill.
   When every item is `[x]`, delete this folder and the `reverse-engineer-*` skills.

   Status: `[ ]` todo · `[~]` drafted as change, awaiting review/archive · `[x]` archived into openspec/specs · `[-]` skipped (reason given)

   ## M1 - <Milestone: what the user can do now>

   - [ ] **F01 `capability-path`** (new) - One-line summary of the user-observable behavior this increment adds.
     - Scope: what is in - and explicitly what is deferred to later items (by ID).
     - Acceptance (UI): `test/tests/x.spec.ts` ("existing UI test title", ...); (to write) "missing UI test title"
     - Supplementary: optional API/DB-level tests owned by this item ("test title", ...)
     - Sources: `client/src/app/...`, `server/src/main/java/.../XController.java`
     - Notes: optional (depends on Fxx, open questions)
   - [ ] **F02 `capability-path`** (extends) - ...
   ```

   - Acceptance (UI) is mandatory and never empty. A test is "UI" only if it drives the browser and asserts on what the user sees.

   - `(new)` marks the first item of a capability, `(extends)` every later one.
   - IDs (`F01`, `F02`, ...) are stable; on refresh append new IDs after the highest existing one, even if placed in an earlier milestone. Position in the file, not ID, defines order.
   - Sources list the main entry points and the exact E2E test titles the increment covers, so the next session can start fast and every test is owned by exactly one item.

6. **Self-check before finishing**
   - Every E2E test title is assigned to exactly one item (as Acceptance or Supplementary).
   - Every non-skipped item has at least one UI acceptance test (existing or `(to write)`); none relies only on API/DB checks.
   - No item references behavior of a later item; walking the list top to bottom always yields a working app.
   - No item is a horizontal layer or a catch-all; any item with more than ~5 requirements or ~4 tests is split.

7. **Report** a short summary: number of milestones, number of items, the walking skeleton, how many `(to write)` UI acceptance tests are missing today, anything ambiguous you want the user to decide (e.g. whether a component is in scope, alternative orderings). Suggest reviewing/reordering the list, then running `reverse-engineer-feature` in a new session.
