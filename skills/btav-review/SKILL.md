---
name: btav-review
description: Review a diff / branch / PR with a bullet summary of every changed file, clear code locations, plain explanations of problems, and suggested fixes shown in small diffs, using Conventional Comments prefixes and a final verdict line. Use only when explicitly invoked.
argument-hint: "[PR, branch, or range] [spec or plan]"
disable-model-invocation: true
---

# Code review (simple)

Start with a short summary of every changed file. Then make each finding easy to understand: where it is, what goes wrong, and how to fix it. Show a small code diff alongside the explanation. Approve generously.

## What to review

Read [Shared diff selection](references/diff-selection.md) before choosing the source and base. It defines PR, committed-branch, and working-tree scopes, including untracked files and fixed review-loop anchors.

Before reading the diff, read the PR title and description (or the user's framing if it's a local diff). Authorial intent — what the PR claims to do — is what lets you distinguish intentional from accidental changes. Skim mechanical churn (cache-key bumps, lockfiles, regenerated snapshots) once and don't re-flag it.

If the user or calling skill supplies a written spec or plan, or the PR links one, read it before the diff and check the part this change sets out to deliver. If you can't read it, say so on the line above the verdict. A PR description or one-line goal is intent, not a spec.

Read the changed files (not just the hunks) when surrounding context matters for judging an issue. You don't need the whole repo — just enough to be sure a flagged issue is real. If the diff forks or mirrors an existing implementation (parallel bundler configs, host-config variants, sibling adapters), spot-check the canonical version before flagging anything as a "novel" bug or convention violation. Patterns shared with established code are not novel — flag the *delta*, not the inherited shape.

## What to look for

In rough priority order:

- **Bugs** — wrong logic, off-by-one, broken control flow, race conditions, null/undefined that will be dereferenced, wrong API endpoints, leaked credentials, data-loss risks.
- **Regressions** — behavior changes that look unintentional given the diff's stated purpose.
- **Security** — injection, auth bypass, unsafe deserialization, secrets in code.
- **Spec mismatches** — only with a written spec: a requirement that is missing, partly done, or done in a way that changes the agreed scope, behavior, or architecture; or behavior the spec rules out. These are blocking. Quote the spec line in `Problem:`.
- **Project conventions** — read applicable `AGENTS.md`, `CLAUDE.md`, and `GEMINI.md` files (root and any in modified directories) and call out clear violations. Don't invent conventions the project doesn't actually have.
- **Clarity** — only when a small change makes the code obviously easier to read. Bias toward leaving working code alone.
- **Obvious over-engineering introduced by this diff** — only when a smaller replacement is locally provable. Prefer `suggestion:` unless the extra complexity causes a real bug, regression, or convention violation.
- **Reachability check** — before flagging a logic bug, follow at least one call path to confirm the bad input is actually reachable. If reaching the bug requires conditions you can't verify from the diff and surrounding files, downgrade to `question:` rather than `issue:`.

**Severity calibration.** Bugs in production data paths are blocking. Bugs in dev-only paths (debug channels, source maps, error reporters, dev-mode logging) are usually `issue (non-blocking):` unless they corrupt user data or mask security issues. Bugs in tests, fixtures, and tooling are usually `suggestion:`, unless their demonstrated consequence meets the blocking bar, such as preventing a required build or check from running.

**Tooling evidence.** Stay read-only, but use supplied check output or a verified code path as evidence of a defect in the change. For example, a removed import leaving a reachable call undefined is a real defect even if tooling could detect it. Tie failure output to the reviewed version and explain its consequence; don't assume CI exists, covers the change, or passed. Failure output with an unknown cause is a question, not proof of a regression.

### Lenses (sharpen findings — never lower the bar)

A lens is a way of looking at the diff that can help identify a concrete problem. Read the shared [Lens catalog](references/lenses.md) for the six lenses and what each one covers.

## What NOT to flag

Nothing in this list excuses a spec mismatch, even in a file the diff didn't touch. Only the user's approval does.

- Routine formatting and tooling diagnostics already covered by configured checks. Avoid duplicating raw diagnostics; flag a demonstrated defect that breaks intended behavior or a required check, using the evidence and severity rules above.
- Pre-existing code outside the diff. (Exception: if the diff *touches* a line and the surrounding context reveals a serious bug introduced by these changes, flag it.)
- Missing tests or docs unless the project explicitly requires them.
- Stylistic preferences not grounded in a real readability or correctness gain.
- Over-engineering hunts that turn the review into a cleanup pass. Cap simplification comments to one or two high-signal items unless the complexity causes a correctness problem.
- Changes that are clearly intentional and on-purpose for the PR's goal, even if you'd have done them differently.

If you're not sure whether something is real, drop it. False positives are worse than missed nits.

## Output format

### File summary

Start with a `## Changes` section containing one bullet per changed file in the selected review scope, sorted by repository-relative path:

```text
- `package-lock.json`: Updates dependency resolutions.
- `src/api/users.ts:42`: Routes user requests to the staging API.
- `src/hooks/useUserSearch.ts:18`: Adds a search hook with loading and error states.
```

- Keep each bullet to one short sentence describing what changed in behavior or purpose. Use the full repository-relative path so files with the same name remain distinguishable.
- Include every changed file, even when it has no findings or contains only generated, lockfile, formatting, or other mechanical changes. Include non-ignored untracked files when they belong to the selected scope. Skimming mechanical churn does not remove it from the summary.
- Identify added and deleted files. For a rename, use one bullet with `old/path → new/path` and describe any accompanying edits; sort it by the new path.
- Add verified line references from the version being reviewed when they help locate the change. Omit them for deleted files or when unavailable or unhelpful.
- Keep these bullets descriptive. Put review findings and suggested code diffs in the findings section.

### Findings

If there are findings, follow the summary with a `## Findings` section. Use these six prefixes, in this severity order:

| Prefix | Meaning | Blocks merge? |
|---|---|---|
| `issue (blocking):` | Bug, regression, security/data-loss risk, spec mismatch, or clear convention violation that must be fixed before merge | Yes |
| `issue (non-blocking):` | Real problem but small enough that the PR can ship and a follow-up handles it | No |
| `suggestion:` | A clearer / safer / more idiomatic way to write the same code | No |
| `question:` | You don't understand intent — ask the author | No |
| `nitpick:` | Naming, micro-style. Author free to ignore | No |
| `praise:` | Something done well worth a quick callout. Use sparingly | No |

### Shape of every comment

````
<prefix> <one-line summary>

<file>:<line> · <function, component, or module>

Problem: <what goes wrong and its concrete consequence>
Fix: <the smallest supported change>

```diff
- <old code>
+ <suggested code>
```
````

Use verified line numbers from the version being reviewed, pointing to the relevant changed code. Include the enclosing function, component, or module when it helps locate the code; omit it when redundant or unavailable.

The reader should understand each finding without decoding the diff. The summary names the defect; `Problem:` gives the triggering condition and consequence for bugs, or the specific reading difficulty for clarity suggestions; `Fix:` gives the change plus anything the diff can't show, such as why the replacement is safe. Keep each to one short sentence, and don't restate one in another.

Show only the code needed to understand the change. Match the surrounding behavior and conventions; do not invent fallback values, APIs, or replacement code without evidence. If the problem is confirmed but an exact patch is not supported, describe the fix in words and omit the diff.

`issue` and `suggestion` comments always include `Problem:` and `Fix:`. For `nitpick:`, `question:`, and `praise:`, keep the summary and location and add only what the reader needs: a one-line diff, a brief question, or a sentence.

### Order

1. Start with the file summary.
2. Group findings by severity, blocking first. Within a group, order by file.
3. End with a single verdict line:
   - `Verdict: approve` — no blocking issues. This is the default whenever everything is `suggestion:` / `question:` / `nitpick:` / `praise:` / non-blocking.
   - `Verdict: request changes` — at least one `issue (blocking):`. Reserved for things that genuinely can't merge as-is.

### When there's nothing to flag

Keep the file summary, omit the findings section, and end with `Verdict: approve — no issues found.` For example:

```text
## Changes

- `docs/setup.md → docs/install.md`: Renames the installation guide.
- `src/legacy.ts`: Deletes the legacy adapter.
- `src/utils/date.ts:1`: Adds shared date-formatting helpers.

Verdict: approve — no issues found.
```

If the selected scope has no changed files, output:

```text
No changed files.

Verdict: approve — no issues found.
```

Don't list unchanged files you checked or add a footer.

## Style rules

- **Use plain, concrete language.** Avoid jargon, design-law names, and vague claims such as "cleaner," "more robust," or "bad practice." Keep technical names when they identify the actual code.
- **No emojis. No "Generated with Claude" footers.** This is inline output, not a posted comment.
- **Approve generously** — treat blocking severity as a real bar. Reserve `request changes` for diffs that actually shouldn't merge.
- **Don't run** the build, typechecker, linter, or tests. Don't post anywhere. Print the review and stop.

## Worked example

Input: a TypeScript PR accidentally switches the production user fetch to a staging URL; the surrounding module already imports the environment-specific `API_BASE_URL`. It also adds a search hook that lets an older response overwrite newer results (the codebase has no request-cancellation pattern), filters inactive users out of search without explaining that behavior change, and updates dependency resolutions in the lockfile.

Output:

````
## Changes

- `package-lock.json`: Updates dependency resolutions.
- `src/api/users.ts:42`: Routes production user requests to the staging API.
- `src/hooks/useUserSearch.ts:18`: Adds a search hook with loading and error states.
- `src/search/users.ts:27`: Excludes inactive users from search results.

## Findings

issue (blocking): hardcoded staging URL

src/api/users.ts:42 · fetchUsers()

Problem: Production builds request users from staging.
Fix: Use `API_BASE_URL`, which this module already imports for its other requests.

```diff
- fetch('https://staging.api.example.com/users')
+ fetch(`${API_BASE_URL}/users`)
```

issue (non-blocking): older search results can overwrite newer ones

src/hooks/useUserSearch.ts:31 · useUserSearch()

Problem: When two searches overlap, the slower response sets `results` last, so the list can show matches for the previous query.
Fix: Ignore responses whose query no longer matches the input.

question: confirm whether search should hide inactive users

src/search/users.ts:27 · searchUsers()

The new filter removes inactive users from every search result; is that intended?

Verdict: request changes
````
