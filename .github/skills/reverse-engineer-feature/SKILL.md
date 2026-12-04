---
name: reverse-engineer-feature
description: Reverse engineer the next increment from the incremental release plan in openspec/reverse-engineering/FEATURES.md into an OpenSpec change (proposal, delta spec, design, tasks) based on the existing source code and tests. Use when the user says "reverse engineer the next feature", "next feature", "next increment", or names an item ID like "reverse engineer F07". Temporary skill - delete once every item is specified.
allowed-tools: Bash(openspec:*)
license: MIT
metadata:
  temporary: true
---

**Change ID**: throughout this skill, `<change-id>` is `reverse-engineer-`, the lowercase item ID, `-`, then the capability path with every `/` replaced by `-` (e.g. F07 `identity/user-auth` → `reverse-engineer-f07-identity-user-auth`). The item ID is needed because several increments extend the same capability. Always use this normalized ID for `openspec` commands and change folders; use the raw `<capability-path>` only for spec paths under `specs/`.

Pick ONE item from `openspec/reverse-engineering/FEATURES.md`, study how the existing application implements it, and capture its current behavior as an OpenSpec change that the user can review and then archive into `openspec/specs/`.

**The inventory is an incremental release plan**: items are small, vertical, releasable increments ordered as if the app were rebuilt from scratch, grouped into milestones. An item marked `(new)` creates a capability; `(extends)` adds to a capability an earlier item created. Specify **only the increment's scope** - behavior listed as deferred to later items stays out, even if it lives in the same code or the same test file. Requirements may only rely on behavior specified by earlier items. Where today's code shows the final form of something the increment only introduces in a simpler form (e.g. a configurable value that a later item makes configurable), specify the simpler form - the later item will MODIFY it.

**Goal**: the specs, applied in order, must let someone rebuild the app from scratch on any stack, one release at a time, ending with identical user-observable behavior. Document what the system does **today** - not what it should do. No new features, no fixes.

**Testing principles (non-negotiable)**: the rebuild follows the **testing trophy** and **TDD**. Each scenario is an acceptance criterion that a rebuild writes first as a failing, browser-driven E2E test and then makes pass. Therefore every scenario MUST be verifiable through the UI: GIVEN state arranged the way a test can (seeded data, mock external service responses, a device/plugin API call, a scheduler run), WHEN the user (or that external actor) acts, THEN what the **user sees** in the browser - using roles, labels and visible text. API-status or database assertions may appear only as additional AND-lines of a scenario that already has a UI-visible THEN. For deliverables with their own UI (e.g. the KOReader plugin), the scenarios are accepted by running the real host application with the deliverable installed and asserting on its screen and/or the web app. If an in-scope behavior has no UI-visible outcome, do not write a scenario for it alone: attach it as a constraint to a UI-verifiable requirement, or report it as not UI-testable.

**Boundary**: Do not edit application source code or tests. Only write under `openspec/`. Process exactly one item per run, then stop.

---

## Steps

1. **Sync statuses from previous sessions**
   - Read `openspec/reverse-engineering/FEATURES.md`. If missing, stop and tell the user to run `reverse-engineer-inventory` first.
   - For every `[~]` item: if its change `<change-id>` is no longer active (`openspec list --json`) and appears under `openspec/changes/archive/`, mark it `[x]`.
   - If any `[~]` item is still an active (unarchived) change, mention it to the user. Continue only if the item you pick is not blocked by them (see step 2).

2. **Pick the item**
   - If the user named an ID or capability, use it. Otherwise take the first `[ ]` item from the top (file order, not ID order, defines the sequence).
   - If the item is `(extends)` and any earlier item of the same capability is still `[ ]` or `[~]`, stop and ask the user to specify/review and archive that item first - a delta spec needs the base spec in `openspec/specs/`. Skipped (`[-]`) items count as satisfied and do not block. If the capability's spec does not exist because its `(new)` item was skipped, ask the user whether to treat this item as `(new)`. Offer the next `[ ]` item that is unblocked as an alternative.
   - If no `[ ]` items remain, report that the inventory is complete and list what is left to archive (`[~]`). When everything is `[x]`/`[-]`, suggest deleting `openspec/reverse-engineering/` and both `reverse-engineer-*` skills (in `.github/skills/`), and continuing with the normal OpenSpec workflow (`openspec-propose` → `openspec-apply-change` → `openspec-archive-change`).
   - Announce: "Reverse engineering **F<nn> `<capability-path>`** (new|extends) - <milestone>".

3. **Research the existing behavior** (read, don't guess)
   - Run `openspec list --specs`; read the current spec of this capability (for `(extends)`) and related specs (`openspec show "<id>" --type spec`) so you don't duplicate requirements already owned elsewhere - reference them instead.
   - Read the item's Scope: what is in, and what is deferred to which later items. Read those later items too, so you know exactly where the boundary is.
   - Start from the item's Sources, then follow the code: UI (routes, components, templates, form validation, empty/error states, texts users see), API (endpoints, request/response shapes, status codes, auth), persistence (stored fields, constraints, defaults), background jobs, external service calls, configuration. Extract only what the increment needs.
   - Cover exactly the E2E tests listed in the item's Acceptance (UI) and Supplementary lines; every one of them must appear as at least one scenario. Items marked `(to write)` must also become scenarios, phrased so that the missing UI test can be written directly from them. Note in-scope behaviors that exist in code but are **untested**, and existing tests that only assert on API/DB.
   - If you find in-area behavior owned by no item, do not silently absorb it: report it and propose a new item for it (step 6).
   - If the increment turns out larger than ~5 requirements or ~4 tests, narrow it: specify a cohesive, releasable part and split the remainder into new `(extends)` items (next free IDs, placed right after this one).

4. **Create the change** `<change-id>`:
   ```bash
   openspec new change "<change-id>"
   ```
   Then for each artifact run `openspec instructions <artifact> --change "<change-id>"` and follow its template and rules, with these adaptations for reverse engineering:

   - **proposal.md**
     - Why: "Increment F<nn> of the from-scratch release plan: <one-line summary>. Captures existing behavior reverse engineered from the current implementation. No behavior change."
     - What Changes: "No code changes. Adds/extends the spec with existing behavior." Then list what this increment adds, and what is deliberately deferred (with item IDs).
     - Capabilities: `(new)` items → New Capabilities with `<capability-path>`; `(extends)` items → Modified Capabilities with `<capability-path>`.
     - Impact: list the source and test files the spec was derived from.

   - **specs/<capability-path>/spec.md** - the main deliverable (a delta spec)
     - `(new)`: `## Purpose` + `## ADDED Requirements`.
     - `(extends)`: `## ADDED Requirements` for new behavior, and `## MODIFIED Requirements` (full updated requirement text, same header as in the current spec) when the increment changes an earlier requirement, e.g. a hard-coded default becoming configurable.
     - Stack-agnostic behavior contract: observable UI behavior (in terms of what users see/do, labels and accessible roles where tests rely on them), API contracts (method, path, payload fields, status codes) where clients or external systems depend on them, persisted data semantics, validation rules, permissions, error cases, external integrations (which service, what is sent/received - at the contract level), timings/schedules, limits and defaults.
     - No class names, framework names (Angular, Spring, JPA...) or library choices.
     - SHALL/MUST in requirement text. Every requirement has at least one `#### Scenario:` with **WHEN**/**THEN** (and **GIVEN**/**AND** where helpful). Use concrete example values taken from tests/fixtures. Every scenario's THEN states what the user sees in the UI (see Testing principles); name the visible texts, roles and labels a test will select on.

   - **design.md** - Start with **"Acceptance test plan (TDD)"**: a table mapping each scenario to its UI E2E test - existing title + file, or `to write` - with how the GIVEN is arranged (seed helper, mock server fixture, device API call) and which UI elements the THEN asserts on. Then "Current implementation reference" limited to this increment: the slice of data model (tables/fields), endpoints, key algorithms, external API details, config/env vars and notable quirks a rebuild needs for this release. Plus a section **"Observations"** with: in-scope behaviors that are untested, suspected bugs or inconsistencies found (documented as-is, not fixed), boundary decisions (what you kept out and why), and open questions for the reviewer.

   - **tasks.md** - review checklist (no implementation work), e.g.:
     ```markdown
     ## 1. Review
     - [ ] 1.1 Review spec requirements against the running application
     - [ ] 1.2 Confirm every scenario is verifiable through the UI and mapped in the acceptance test plan
     - [ ] 1.3 Confirm the increment boundary (nothing from later items leaked in)
     - [ ] 1.4 Resolve open questions in design.md
     - [ ] 1.5 Archive the change to merge the spec into openspec/specs
     ```

5. **Validate**: `openspec validate "<change-id>" --strict`. Fix all issues.

6. **Update the inventory**: mark the item `[~]` and append `- Change: openspec/changes/<change-id>/`. Add any split-off or newly discovered items (next free IDs, placed where they belong in the release order, with Scope/Sources), and adjust the Scope of neighbouring items if the boundary moved.

7. **Report and stop**
   - Summary: number of requirements/scenarios, how many scenarios have an existing UI test vs. `to write`, what the app can do after this increment, the open questions and suspicious behaviors from design.md, any untested behavior, inventory changes.
   - Next steps for the user: review/edit the change files; when satisfied, tick the tasks and archive it with the `openspec-archive-change` skill (this merges the spec into `openspec/specs/` and is required before later `(extends)` items of the same capability); then run `reverse-engineer-feature` again in a new session for the next item.
