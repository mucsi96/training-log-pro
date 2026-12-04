---
name: reverse-engineer-inventory
description: Build or refresh the feature inventory (to-do list) used to reverse engineer the existing application into OpenSpec specs. Use when the user asks to "inventory features", "list all features for reverse engineering", "create the reverse engineering to-do list", or "refresh the feature inventory". Temporary skill - delete once every feature is specified.
allowed-tools: Bash(openspec:*)
license: MIT
metadata:
  temporary: true
---

Create (or refresh) `openspec/reverse-engineering/FEATURES.md`: a table of contents of every user-observable feature of this application, written as a checklist. A separate skill, `reverse-engineer-feature`, later picks items from this list one at a time and turns each into an OpenSpec spec.

**Goal of the whole effort**: the specs in `openspec/specs/` must eventually describe the application so completely that it could be rebuilt from scratch on a different stack (for example React + Rust) and still pass an equivalent behavioral test suite. So the inventory is about *behavior*, not about code structure.

**Boundary**: This skill only writes `openspec/reverse-engineering/FEATURES.md`. Do not create changes, specs or edit source code.

---

## Steps

1. **Check current state**
   - Run `openspec list --specs` to see capabilities already specified.
   - If `openspec/reverse-engineering/FEATURES.md` exists, read it. You are *refreshing*: keep every existing item, its ID, its status marker and its notes. Only add missing features, and flag (do not delete) items that no longer exist in code with `(obsolete?)`.

2. **Survey the application** (be thorough; use the explore subagent in parallel for big areas if available)
   - Read `README.md`, `AGENTS.md`, `docs/`, `TODO.md` for the product overview.
   - **Tests first** - E2E tests (`test/tests/**`) are the best catalogue of user-visible behavior. List every spec file and its `test(...)` / `describe(...)` titles.
   - Client routes, pages, dialogs and main components (`client/src/**`).
   - Server REST controllers / endpoints, scheduled jobs, background workers, startup behavior, external integrations (`server/src/**`).
   - Database schema / migrations (persisted data the features depend on).
   - Other deliverables in the repo (e.g. `koreader-plugin/`, `mock_*_server/`, `scripts/`, deploy configuration) - decide whether each is product behavior (include) or pure tooling/test infrastructure (include as a cross-cutting item only if a rebuild must reproduce it).
   - Cross-cutting concerns: authentication/authorization, error handling, configuration/env vars, health checks, observability, i18n, responsive/mobile behavior, accessibility.

3. **Group into capabilities**
   - One item = one future OpenSpec capability (`openspec/specs/<capability-path>/spec.md`).
   - Name each with a durable kebab-case capability path describing behavior (e.g. `card-review`, `pdf-word-extraction`), not implementation (`CardController`) and not work (`add-cards`).
   - Choose cohesive, medium-sized boundaries: one spec should be reviewable in one session (roughly 3-15 requirements). Split large areas; merge trivial ones. Avoid catch-all capabilities like `misc` or `api`.
   - If a capability already exists in `openspec/specs/`, mark it `[x]` with its existing path.

4. **Order the list** so foundational capabilities come first (auth, core domain data, navigation) and features that depend on them come later. `reverse-engineer-feature` processes items top to bottom.

5. **Write `openspec/reverse-engineering/FEATURES.md`** using exactly this format:

   ```markdown
   # Feature Inventory (reverse engineering to-do)

   Temporary file. Each item becomes one OpenSpec capability under `openspec/specs/`.
   Process items one at a time with the `reverse-engineer-feature` skill.
   When every item is `[x]`, delete this folder and the `reverse-engineer-*` skills.

   Status: `[ ]` todo · `[~]` drafted as change, awaiting review/archive · `[x]` archived into openspec/specs · `[-]` skipped (reason given)

   ## <Area name>

   - [ ] **F01 `capability-path`** - One-line summary of the user-observable behavior.
     - Sources: `client/src/app/...`, `server/src/main/java/.../XController.java`, `test/tests/x.spec.ts`
     - Notes: optional (dependencies on other items, open questions)
   ```

   - IDs (`F01`, `F02`, ...) are stable; on refresh append new IDs after the highest existing one, even if placed in an earlier area.
   - Sources list the main entry points (not every file) so the next session can start fast.

6. **Report** a short summary: number of areas, number of items, anything ambiguous you want the user to decide (e.g. whether a component is in scope). Suggest reviewing/reordering the list, then running `reverse-engineer-feature` in a new session.
