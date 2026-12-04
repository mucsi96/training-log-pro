---
name: reverse-engineer-feature
description: Reverse engineer the next unfinished feature from openspec/reverse-engineering/FEATURES.md into an OpenSpec change (proposal, spec, design, tasks) based on the existing source code and tests. Use when the user says "reverse engineer the next feature", "next feature", or names a feature ID like "reverse engineer F07". Temporary skill - delete once every feature is specified.
allowed-tools: Bash(openspec:*)
license: MIT
metadata:
  temporary: true
---

**Change ID**: throughout this skill, `<change-id>` is `reverse-engineer-` followed by the capability path with every `/` replaced by `-` (e.g. `identity/user-auth` → `reverse-engineer-identity-user-auth`). Always use this normalized ID for `openspec` commands and change folders; use the raw `<capability-path>` only for spec paths under `specs/`.

Pick ONE feature from `openspec/reverse-engineering/FEATURES.md`, study how the existing application implements it, and capture its current behavior as an OpenSpec change that the user can review and then archive into `openspec/specs/`.

**Goal**: the spec must let someone rebuild this feature from scratch on any stack with identical user-observable behavior. Document what the system does **today** - not what it should do. No new features, no fixes.

**Boundary**: Do not edit application source code or tests. Only write under `openspec/`. Process exactly one feature per run, then stop.

---

## Steps

1. **Sync statuses from previous sessions**
   - Read `openspec/reverse-engineering/FEATURES.md`. If missing, stop and tell the user to run `reverse-engineer-inventory` first.
   - For every `[~]` item: if `openspec/specs/<capability-path>/spec.md` exists and no active change `<change-id>` remains (`openspec list --json`), mark it `[x]`.
   - If any `[~]` item is still an active (unarchived) change, mention it to the user, but continue - drafts can be reviewed in parallel.

2. **Pick the feature**
   - If the user named an ID or capability, use it. Otherwise take the first `[ ]` item from the top.
   - If no `[ ]` items remain, report that the inventory is complete and list what is left to archive (`[~]`). When everything is `[x]`/`[-]`, suggest deleting `openspec/reverse-engineering/` and both `reverse-engineer-*` skills (in `.github/skills/`), and continuing with the normal OpenSpec workflow (`openspec-propose` → `openspec-apply-change` → `openspec-archive-change`).
   - Announce: "Reverse engineering **F<nn> `<capability-path>`**".

3. **Research the existing behavior** (read, don't guess)
   - Run `openspec list --specs`; read related existing specs (`openspec show "<id>" --type spec`) so you don't duplicate requirements already owned by another capability - reference them instead.
   - Start from the "Sources" in the inventory item, then follow the code: UI (routes, components, templates, form validation, empty/error states, texts users see), API (endpoints, request/response shapes, status codes, auth), persistence (stored fields, constraints, defaults), background jobs, external service calls, configuration.
   - Read the E2E tests and unit tests for the feature. Every tested behavior must appear as a scenario. Note behaviors that exist in code but are **untested**.
   - If the feature is unexpectedly large, it's fine to narrow it: specify a cohesive part and split the remainder into new inventory items (next free IDs, placed right after this one).

4. **Create the change** `<change-id>`:
   ```bash
   openspec new change "<change-id>"
   ```
   Then for each artifact run `openspec instructions <artifact> --change "<name>"` and follow its template and rules, with these adaptations for reverse engineering:

   - **proposal.md**
     - Why: "Capture existing behavior of <feature> as a specification (reverse engineered from the current implementation). No behavior change."
     - What Changes: "No code changes. Adds spec for existing behavior."
     - Capabilities → New Capabilities: the single `<capability-path>` (or existing path under Modified if extending an existing spec).
     - Impact: list the source and test files the spec was derived from.

   - **specs/<capability-path>/spec.md** - the main deliverable
     - `## Purpose` + `## ADDED Requirements`.
     - Stack-agnostic behavior contract: observable UI behavior (in terms of what users see/do, labels and accessible roles where tests rely on them), API contracts (method, path, payload fields, status codes) where clients or external systems depend on them, persisted data semantics, validation rules, permissions, error cases, external integrations (which service, what is sent/received - at the contract level), timings/schedules, limits and defaults.
     - No class names, framework names (Angular, Spring, JPA...) or library choices.
     - Use SHALL/MUST in requirement text. Every requirement has at least one `#### Scenario:` with **WHEN**/**THEN** (and **GIVEN**/**AND** where helpful). Use concrete example values taken from tests/fixtures.

   - **design.md** - "Current implementation reference": a concise map for a future rebuild that does not belong in the spec: data model (tables/fields), endpoints list, key algorithms (e.g. scheduling formulas), external API details, config/env vars, notable quirks. Plus a section **"Observations"** with: behaviors that are untested, suspected bugs or inconsistencies found (documented as-is, not fixed), and open questions for the reviewer.

   - **tasks.md** - review checklist (no implementation work), e.g.:
     ```markdown
     ## 1. Review
     - [ ] 1.1 Review spec requirements against the running application
     - [ ] 1.2 Resolve open questions in design.md
     - [ ] 1.3 Archive the change to add the spec to openspec/specs
     ```

5. **Validate**: `openspec validate "<change-id>" --strict`. Fix all issues.

6. **Update the inventory**: mark the item `[~]` and append `- Change: openspec/changes/<change-id>/`. Add any split-off items.

7. **Report and stop**
   - Summary: number of requirements/scenarios, the open questions and suspicious behaviors from design.md, any untested behavior.
   - Next steps for the user: review/edit the change files; when satisfied, tick the tasks and archive it with the `openspec-archive-change` skill (this merges the spec into `openspec/specs/`); then run `reverse-engineer-feature` again in a new session for the next item.
