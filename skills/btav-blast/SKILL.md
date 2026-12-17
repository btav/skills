---
name: btav-blast
description: Map what a change could break beyond the diff, including stale assumptions in older PRs or branches. Rank affected callers, contracts, and behaviors by risk with honest evidence levels. Analysis only. Use only when explicitly invoked.
disable-model-invocation: true
---

# Blast radius

Invoked explicitly via `/btav-blast` in Claude and Antigravity, `$btav-blast` in Codex, or `/skill:btav-blast` in Pi. Do not auto-fire on adjacent phrasings.

Trace the diff outward. Rank what could break. Say how sure you are. Stop.

Use `btav-review` to judge the diff itself; use this to find what the diff can break *elsewhere* — the consumers and contracts the review doesn't look at.

## What to analyze

Read [Shared diff selection](../btav-review/references/diff-selection.md) before choosing the source and base. It defines PR, committed-branch, and working-tree scopes, including untracked files.

Before tracing, read the PR title and description (or the user's framing if it's a local diff). Authorial intent tells you which behavior changes were deliberate, so you can separate an intended contract change from an accidental break.

## How to trace

1. **Inventory the touched surfaces.** For each hunk, note anything something else could depend on: exported signatures, return shapes, error shapes, ordering or timing, config keys and defaults, env vars, CLI flags, persisted formats (schemas, cached blobs, wire formats), public endpoints. Hyrum's Law applies — consumers can depend on any observable behavior, not just the typed contract.
2. **Trace consumers.** Grep and read for callers, importers, subclasses, templates, configs, and tests that encode the old behavior. Follow a concrete call path for `traced` risks; when the trail stops earlier, use `read` or `assumed` and state what would confirm it.
3. **Mark the edge of view.** Consumers you can't see from this repo (other services, published packages, stored data written by old code) are findings, not omissions — list them under `Out of view`.

## Older PRs and branches

When assessing an older change or whether it still fits its target base, compare its original intent and touched surfaces with available target-base history since divergence. Use the actual PR base from the shared diff-selection guide. Look for replaced APIs, moved ownership, or an original problem already solved elsewhere. Age and a conflict-free diff do not establish a risk by themselves.

Trace a concrete consequence, such as retries added by the PR now nesting inside retries owned by the base's transport. Report it within the existing risk format, retaining the evidence levels below. If the goal is already satisfied but no additional breakage is supported, note that under `Change surface` without inventing a risk or recommending closure.

Name the inspected base ref and commit under `Change surface`, and cite the version of base code used as evidence (`<sha>:<path>:<line>`). Disclose unconfirmed freshness under `Out of view`. If the selected PR diff is available but base history is not, analyze the available diff and put that limitation under `Out of view`; do not invent intervening changes. If the diff itself needs a missing base, follow the shared guide's missing-base rule. Reading history does not authorize fetching, rebasing, pushing, or changing GitHub state.

## Evidence levels

Tag every risk with the strongest level you actually earned:

- `traced` — you followed a concrete path from the change to the consumer and saw the dependency.
- `read` — you read the consumer code but didn't follow the full path.
- `assumed` — inferred from naming or convention; the entry must say what to check to confirm.

Running the code would raise confidence further, but that's out of scope here — the user can ask for it.

## Output format

````
## Change surface
- `path/to/file.ext:12` — <what changed that others can depend on>
- …

## Risks

### 1. <short name> (risk: high | medium | low, evidence: traced | read | assumed)
<1–3 sentences: the mechanism — what breaks, for whom, under what condition.>
- `path/to/consumer.ext:33` — <the dependency you found>

### 2. <short name> (risk: …, evidence: …)
…

## Out of view
- <consumer or system that can't be checked from this repo, and why it matters>, or "none"
````

## Rules

- **Rank risks by severity**, highest first. Cap at 7 — more means you're listing noise, prune.
- **Every `traced` or `read` risk cites at least one `file:line`.** An `assumed` risk states the check that would confirm it.
- **Risk and evidence are independent axes.** A high risk on `assumed` evidence is a legitimate entry — it says "check this first".
- **Don't read more than ~10 files** without finding signal. If nothing outside the diff depends on the changed surfaces, say so and stop.
- **Wrap every code reference in backticks** — paths, identifiers, flags, line numbers.

## What NOT to do

- Don't review the diff itself — no verdicts, no `issue:`/`suggestion:` comments. That's `btav-review`.
- Don't flag risks internal to the diff (a bug in the new code is a review finding, not blast radius).
- Don't propose fixes. The output is a map, not a patch.
- Don't run the build, typechecker, linter, or tests. Reading and reasoning only.
- Don't pad. A change with no external consumers gets a short honest report.

## Style rules

- **No emojis. No "Generated with Claude" footers.**
- Mechanism over adjectives — say *what breaks and for whom*, not "this could be risky".
- Print the report and stop.

## Worked example

Input: a branch that changes `getUser()` to return `null` instead of throwing on a missing user, and renames the `DB_TIMEOUT` env var to `DATABASE_TIMEOUT_MS`.

Output:

````
## Change surface
- `src/api/users.ts:41` — `getUser()` now returns `null` on a missing user instead of throwing `NotFoundError`.
- `src/config.ts:12` — config key renamed `DB_TIMEOUT` to `DATABASE_TIMEOUT_MS`.

## Risks

### 1. Callers relying on the throw now proceed with `null` (risk: high, evidence: traced)
`renderProfile` wraps `getUser` in `try/catch` and treats catch as its 404 path; with the throw gone it dereferences `user.email` and crashes instead.
- `src/pages/profile.ts:27` — `catch (e) { return notFound() }` is the only missing-user handling; `user.email` is read unguarded at line 31.

### 2. Deployed environments still set the old env var (risk: high, evidence: read)
`config.ts` reads only the new name and falls back to `5000`, so every environment defining `DB_TIMEOUT` silently reverts to the default timeout.
- `infra/prod.env:7` — sets `DB_TIMEOUT=30000`; nothing sets `DATABASE_TIMEOUT_MS`.

### 3. Other `getUser` call sites may skip null handling (risk: medium, evidence: assumed)
Twelve call sites import `getUser`; one was traced (risk 1), the rest inferred from grep. Check each for a missing-`null` guard before trusting this is contained.

## Out of view
- The ops runbook and any CI secrets that reference `DB_TIMEOUT` aren't in this repo.
````

## Worked example — stale ownership

Input: an older PR adds a three-attempt retry wrapper around `transport.request()`. The inspected base, `origin/main` at `def456`, now routes that call through a transport that already makes three attempts. Both call paths were traced; the freshness of `origin/main` has not been confirmed.

Output:

````
## Change surface
- `src/api/client.ts:22` — adds three attempts around `transport.request()`.
- Inspected base: `origin/main` at `def456`; freshness unconfirmed.

## Risks

### 1. Retry ownership overlaps (risk: medium, evidence: traced)
If the PR's wrapper is applied to the inspected base, one failing request can make nine attempts because the base's transport also retries three times.
- `src/api/client.ts:22` — the PR retries `transport.request()` three times.
- `def456:src/net/transport.ts:18` — the inspected base makes three attempts per call.

## Out of view
- The remote base may have advanced beyond `def456`; its current retry behavior is unverified.
````
