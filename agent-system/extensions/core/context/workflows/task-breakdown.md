<!-- Context: workflows/task-breakdown | Priority: high | Version: 2.0 | Updated: 2025-01-21 -->

# Task Breakdown Guidelines

## Quick Reference

**When to Use**: 4+ files, >60 min effort, complex dependencies, multi-step coordination

**Process**: Scope → Phases (ordering/territory edges, not themes) → Small Tasks → Dependencies → Estimates

**Template Sections**: Overview, Prerequisites, Tasks (by Phase), Testing Strategy, Total Estimate, Notes

**Best Practices**: Keep tasks small and independently verifiable, make dependencies clear, include verification, be realistic with estimates

---

## Purpose
Framework for breaking down complex tasks into manageable, sequential subtasks.

## When to Use
Reference this when:
- Task involves 4+ files
- Estimated effort >60 minutes
- Complex dependencies exist
- Multi-step coordination needed
- User requests task breakdown

## Breakdown Process

### 1. Understand the Full Scope
- What's the complete requirement?
- What are all the components needed?
- What's the end goal?
- What are the constraints?

### 2. Identify Major Phases
- A phase boundary requires a real ordering constraint (a later step genuinely cannot start or
  be verified until an earlier one lands) or a real file-territory constraint (non-overlapping
  ownership permitting concurrent dispatch within the same wave).
- A thematic or feature-based grouping alone is NOT sufficient grounds for a phase boundary: if
  two groupings share no ordering edge and no territory conflict, they belong in one phase, not
  two.
- What must happen first? What can happen in parallel? What depends on what?

### 3. Break Into Tasks
- Group tasks into a phase by the ordering/territory rule above, never by a time ceiling.
- Clear, actionable items
- Independently completable
- Easy to verify completion

### 4. Define Dependencies
- What must be done first?
- What can be done in parallel?
- What blocks what?
- What's the critical path?

### 5. Estimate Effort
- Realistic time estimates
- Include testing time
- Account for unknowns
- Add buffer for complexity

## Breakdown Template

```markdown
# Task Breakdown: {Task Name}

## Overview
{1-2 sentence description of what we're building}

## Prerequisites
- [ ] {Prerequisite 1}
- [ ] {Prerequisite 2}

## Tasks

### Phase 1: {Phase Name}
**Goal:** {What this phase accomplishes}
**Verification Tier:** {one of `prose`, `local`, `interface`, `full` -- see plan-format.md's
`## Verification Tiers` section; this is the phase-level tier, distinct from each task's own
item-level `**Verification:**` line below}
**Tier Justification:** {conditional -- required on every non-final phase, omitted on the final
phase; one sentence naming the specific covering check or the specific cross-cutting surface no
cheaper tier covers -- see plan-format.md's `## Verification Tiers` section}

- [ ] **Step 1.1:** {Description}
  - **Files:** {files to create/modify}
  - **Estimate:** {time estimate}
  - **Dependencies:** {none / task X}
  - **Verification:** {how to verify it's done}

- [ ] **Step 1.2:** {Description}
  - **Files:** {files to create/modify}
  - **Estimate:** {time estimate}
  - **Dependencies:** {step 1.1}
  - **Verification:** {how to verify it's done}

### Phase 2: {Phase Name}
**Goal:** {What this phase accomplishes}
**Verification Tier:** {one of `prose`, `local`, `interface`, `full`}
**Tier Justification:** {conditional -- required on every non-final phase, omitted on the final
phase; see plan-format.md's `## Verification Tiers` section}

- [ ] **Step 2.1:** {Description}
  - **Files:** {files to create/modify}
  - **Estimate:** {time estimate}
  - **Dependencies:** {phase 1 complete}
  - **Verification:** {how to verify it's done}

## Testing Strategy
- [ ] Unit tests for {component}
- [ ] Integration tests for {flow}
- [ ] Manual testing: {scenarios}

## Total Estimate
**Time:** {X} hours
**Complexity:** {Low / Medium / High}

## Notes
{Any important context, decisions, or considerations}
```

## Example Breakdown

```markdown
# Task Breakdown: User Authentication System

## Overview
Build authentication system with login, registration, and password reset.

## Prerequisites
- [ ] Database schema designed
- [ ] Email service configured

## Tasks

### Phase 1: Core Authentication
**Goal:** Basic login/logout functionality
**Verification Tier:** interface (new user model and login endpoint are called from multiple
route handlers, so verification spans the changed module plus its direct dependents)
**Tier Justification:** Build of `models/user.js` and `routes/auth.js` plus their enumerated
direct dependents (`controllers/auth.js`, the two route handlers that call the login endpoint)
covers the new signature; nothing beyond that one-hop set is touched.

- [ ] **Step 1.1:** Create user model and database schema
  - **Files:** `models/user.js`, `migrations/001_users.sql`
  - **Estimate:** 1 hour
  - **Dependencies:** none
  - **Verification:** Can create user in database

- [ ] **Step 1.2:** Implement password hashing
  - **Files:** `utils/password.js`
  - **Estimate:** 30 min
  - **Dependencies:** Step 1.1
  - **Verification:** Passwords are hashed, not plain text

- [ ] **Step 1.3:** Create login endpoint
  - **Files:** `routes/auth.js`, `controllers/auth.js`
  - **Estimate:** 1.5 hours
  - **Dependencies:** Step 1.1, 1.2
  - **Verification:** Can login with valid credentials

### Phase 2: Registration
**Goal:** New user registration
**Verification Tier:** local (registration endpoint and validation are confined to the auth
module; no externally visible signature changes)
**Tier Justification:** Lint/build of `routes/auth.js`, `controllers/auth.js`, and
`utils/validation.js` is the complete covering check; the new registration path adds no symbol
any other module calls.

- [ ] **Step 2.1:** Create registration endpoint
  - **Files:** `routes/auth.js`, `controllers/auth.js`
  - **Estimate:** 1 hour
  - **Dependencies:** Phase 1 complete
  - **Verification:** Can create new user account

- [ ] **Step 2.2:** Add email validation
  - **Files:** `utils/validation.js`
  - **Estimate:** 30 min
  - **Dependencies:** Step 2.1
  - **Verification:** Invalid emails rejected

### Phase 3: Password Reset
**Goal:** Users can reset forgotten passwords
**Verification Tier:** full (touches shared token generation, email delivery, and auth state
that other flows depend on -- the complete gate set runs for this phase)
**Tier Justification:** Touches shared token generation, email delivery, and auth state that
other flows (login, registration) depend on -- no cheaper tier's enumerated-dependent set covers
a shared, cross-flow surface this broad.

- [ ] **Step 3.1:** Generate reset tokens
  - **Files:** `utils/tokens.js`
  - **Estimate:** 1 hour
  - **Dependencies:** Phase 1 complete
  - **Verification:** Tokens generated and validated

- [ ] **Step 3.2:** Create reset endpoints
  - **Files:** `routes/auth.js`, `controllers/auth.js`
  - **Estimate:** 1.5 hours
  - **Dependencies:** Step 3.1
  - **Verification:** Can request and complete password reset

- [ ] **Step 3.3:** Send reset emails
  - **Files:** `services/email.js`
  - **Estimate:** 1 hour
  - **Dependencies:** Step 3.2
  - **Verification:** Reset emails sent successfully

## Testing Strategy
- [ ] Unit tests for password hashing
- [ ] Unit tests for token generation
- [ ] Integration tests for login flow
- [ ] Integration tests for registration flow
- [ ] Integration tests for password reset flow
- [ ] Manual testing: Complete user journey

## Total Estimate
**Time:** 8.5 hours
**Complexity:** Medium

## Notes
- Use bcrypt for password hashing (industry standard)
- Reset tokens expire after 1 hour
- Rate limit password reset requests
- Email service must be configured before Phase 3
- Phase 3 depends only on "Phase 1 complete" above, not on Phase 2 -- so under
  plan-format.md's `## Verification Tiers` final-phase definition (highest-numbered phase,
  transitively depending on *every* other phase) Phase 3 is NOT this example's final phase,
  despite being last-listed. That is exactly why its `full` tier is stated with a justification
  above rather than being exempt: this is the worked demonstration of a non-final phase
  legitimately declaring `full`.
```

## Best Practices

### Keep Tasks Small
- Size a task to what is independently completable and verifiable, not to a fixed duration
- If a task is doing two unrelated things, break it down further
- Each task should be completable in one sitting

### Make Dependencies Clear
- Explicitly state what must be done first
- Identify parallel work opportunities
- Note blocking dependencies

### Include Verification
- How do you know the task is done?
- What should work when complete?
- How can it be tested?

### Be Realistic with Estimates
- Include time for testing
- Account for unknowns
- Add buffer for complexity
- Better to overestimate than underestimate

### Group Related Work
- A shared feature or component is not itself grounds for a phase boundary — only a real
  ordering or file-territory constraint is (see "Identify Major Phases" above)
- Keep tasks that share no ordering edge and no territory conflict in the same phase, even when
  they serve different features
- Make phases logical and cohesive within the boundary the ordering/territory rule actually
  draws

## Common Patterns

### Database-First Pattern
1. Design schema
2. Create migrations
3. Build models
4. Implement business logic
5. Add API endpoints
6. Write tests

### Feature-First Pattern
1. Define requirements
2. Design interface
3. Implement core logic
4. Add error handling
5. Write tests
6. Document usage

### Refactoring Pattern
1. Add tests for existing behavior
2. Refactor small section
3. Verify tests still pass
4. Repeat for next section
5. Clean up and optimize
6. Update documentation

### Consolidation / Deduplication Pattern
1. Read `context/standards/anchor-pointer-convention.md`'s exclusion-class section first, before
   enumerating any candidate, to separate load-bearing duplication from duplication safe to
   collapse
2. Enumerate collapse/dedup/template-extraction candidates across the targeted corpus
3. Collapse candidates in small tranches, confirming each tranche against the exclusion classes
4. Re-run the affected gate set after each tranche and confirm the finding set is unmoved
5. Record a claim-retention ledger entry per collapsed block, per the exclusion-class record's
   own ledger requirement
6. Repeat for the next tranche until the corpus is exhausted

## Ordering-vs-Thematic Worked Contrast

Same work, two ways to split it, to make the boundary rule concrete rather than abstract.

**The work**: edit three independent config files (A, B, C — no shared territory, no edge
between them), then regenerate one derived artifact that goes stale once any of A/B/C changes,
then redeploy.

**Thematic split (what the boundary rule forbids)**: a phase per file because each "feels like"
its own unit — Phase 1 edits A, Phase 2 edits B, Phase 3 edits C, Phase 4 regenerates and
redeploys. Four phases, three of them separated by no real constraint: nothing about editing B
depends on A having landed, and nothing about territory forces them apart either. Each of those
three phases pays the full per-phase scaffolding (heading transition, progress file, phase
commit) for work that could have landed in one.

**Ordering/territory split (what the rule requires)**: find the actual edge. Here there is
exactly one — the derived artifact cannot be regenerated until the source edits exist. That
yields two phases: Phase 1 edits A, B, and C together (no edge between them, so they share a
phase regardless of how different their content is), Phase 2 regenerates and redeploys (blocked
by Phase 1, the one real edge). Two phases instead of four, same work, same verification
coverage — the files are still each verified on their own merits inside the shared phase.

The lesson generalizes: count the real edges first (ordering, territory), then size phases to
those edges. A high file count or multiple themes inside one phase is not itself a problem; an
edge-free phase boundary is.

## Quick Reference

**Good breakdown:**
- Small, focused tasks
- Phase boundaries backed by a stated ordering or territory constraint, never a time ceiling or
  a thematic grouping alone
- Clear dependencies
- Realistic estimates
- Verification criteria

**Breakdown checklist:**
- [ ] All requirements captured
- [ ] Tasks are small and focused
- [ ] Dependencies identified
- [ ] Estimates are realistic
- [ ] Testing included
- [ ] Verification criteria clear
- [ ] Verification tier assigned per phase
