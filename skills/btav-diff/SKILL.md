---
name: btav-diff
description: Walk a diff hunk-by-hunk with a one-sentence behavior recap per hunk and an optional lens note (YAGNI / DRY / Hyrum / Demeter / premature opt / broken windows). Use only when explicitly invoked.
argument-hint: "[PR, branch, or range]"
disable-model-invocation: true
---

# Hunk walkthrough

Walk the diff hunk-by-hunk. Show, then explain in one breath. Flag a lens only when it sharpens the read.

## What to walk through

Read [Shared diff selection](../btav-review/references/diff-selection.md) before choosing the source and base. It defines PR, committed-branch, and working-tree scopes, including untracked files.

Before reading the diff, read the PR title and description (or the user's framing if it's a local diff). Authorial intent — what the PR claims to do — is what lets you describe each hunk in behavioral terms instead of just narrating the textual edit.

Read the changed files (not just the hunks) when surrounding context matters for explaining a hunk's behavior — e.g. when a hunk's effect depends on an unchanged caller, type, or schema. You don't need the whole repo, just enough to describe the hunk in behavioral terms.

Skim mechanical churn and **group it into a single entry per cause** rather than walking each hunk. Mechanical churn means identical import-path updates, lockfile hunks, and generated-file hunks, plus formatting and whitespace hunks that aren't the point of the PR. The reviewer needs to know it happened, not see it ten times.

## Output format

Each hunk renders as:

````
### `path/to/file.ext` — `@@ -42,5 +42,8 @@`

```diff
@@ -42,5 +42,8 @@ function foo() {
- old line
+ new line
```

#### Change
<one or two plain sentences on what this hunk does in behavioral terms.>

#### Note
<optional, only when a lens applies — leads with the lens name.>

---

### `path/to/next-file.ext` — `@@ -10,3 +10,3 @@`
…
````

Rules:

- **One entry per hunk**, in the order the diff presents them: group by file (in the order files appear in the diff), then top-down by line number within each file.
- **Separate each hunk entry with a horizontal rule (`---`) on its own line.** The rule goes *between* entries — no leading rule before the first hunk, no trailing rule after the last.
- **Always leave a blank line between the closing ``` of the diff block and the `#### Change` heading**, and between `#### Change` and a following `#### Note`. The breathing room is the point.
- **`#### Change` is mandatory.** Describe the *behavior change*, not the textual edit. Prefer "routes user fetches through `API_BASE_URL` instead of a hardcoded staging host" over "replaced string literal with template literal in `fetch()` call".
- **`#### Note` is optional and capped at one sentence**, leading with the lens name (e.g. `Hyrum — callers that depend on the old return shape will break.`). At most one note per hunk; if two lenses apply, pick the one that sharpens the read most. No note is the common case.
- **Wrap every code reference in backticks** — file paths, function/class/variable names, type names, env vars, CLI flags, line numbers (e.g. `Profile.tsx:42`).
- **Group mechanical churn**, as defined above, into a single entry per cause with no `@@` header: e.g. `### Mechanical: import path updates` followed by a `#### Change` section that names the count and the cause.

## Large diffs

When the hunks to walk total more than about 150 lines, let the script copy them instead of retyping them:

1. Save the chosen diff to a file in a new temporary folder outside the repo, and read it there. Add each untracked file with `git diff --no-index -- /dev/null <path>`, which exits 1 even when it works.
2. In the same folder, write `notes.md` in the output format above, but leave out every diff block. Copy each heading's path and `@@` line exactly.
3. Run `scripts/fill-hunks.sh <diff-file> <notes.md> > <walkthrough.md>` from this skill's folder. If it rejects a heading, correct the heading and rerun. It also lists hunks that have no entry: each one must belong to a mechanical group, or it needs an entry.
4. Reply with the walkthrough's full path and nothing else. Don't print the walkthrough or read it back.

If you can't write files or run the script, print the walkthrough as usual.

## Lens notes

Read the shared [Lens catalog](../btav-review/references/lenses.md) for the six lenses and what each one covers. Used here as **observations** rather than verdicts — they help the human reviewer decide where to look harder, nothing more.

Rules for notes:

- **Only when the lens genuinely sharpens the read.** If removing the note would not change what the reviewer pays attention to, drop it.
- **Phrase as observation, not verdict.** "Hyrum — `getUser()` now returns `null` instead of throwing; existing `try/catch` callers will silently get `null`." Not "issue: breaks callers."
- **Never as filler.** Most hunks have no note. That's correct.
- **One note per hunk, maximum.**

## What NOT to do

- **Don't deliver a verdict.** No `Verdict: approve` line, no overall summary at the end. The reviewer is the one with the verdict; you're handing them a clean read.
- **Don't issue prefixed comments** (`issue (blocking):`, `suggestion:`, `nitpick:`, etc.). Notes here lead with a lens name, not a severity prefix.
- **Don't pad.** If the diff already speaks for itself, the `#### Change` body is one short sentence — sometimes just the verb plus the object. Don't restate what the `+`/`-` lines already show.
- **Don't run the build, typechecker, linter, or tests.** Don't post anywhere. Print the walkthrough and stop.

## Style rules

- **No emojis.** No "Generated with Claude" footer. No preamble ("Here's the walkthrough:"). No trailing summary. Print the entries and stop.
- **Show code, then describe it.** The diff block carries the change; the `#### Change` body carries the *intent*. One sentence is usually enough; two is the cap.
- **Backtick every code reference** — paths, identifiers, flags, line numbers.

## Worked example

Input: a small TypeScript PR — replaces a hardcoded staging URL with the configured API base URL, adds a throwing wrapper with no callers in the diff, guards a profile component against missing email addresses, renames a hook's local variable, and updates 14 import paths after moving `utils/date` to `lib/date`.

Output:

````
### `src/api/users.ts` — `@@ -41,4 +41,4 @@`

```diff
@@ -41,4 +41,4 @@ export async function getUser(id: string) {
-  const res = await fetch('https://staging.api.example.com/users/' + id)
+  const res = await fetch(`${API_BASE_URL}/users/${id}`)
   if (!res.ok) return null
   return res.json()
 }
```

#### Change
Uses the configured `API_BASE_URL` for user requests instead of always calling staging.

---

### `src/api/users.ts` — `@@ -55,0 +56,5 @@`

```diff
@@ -55,0 +56,5 @@ export async function getUser(id: string) {
+export async function getUserOrThrow(id: string) {
+  const u = await getUser(id)
+  if (!u) throw new Error(`user ${id} not found`)
+  return u
+}
```

#### Change
Adds a throwing variant of `getUser` for callers that want to bail rather than handle `null`.

#### Note
YAGNI — no caller in this diff uses `getUserOrThrow`; worth confirming a follow-up PR needs it.

---

### `src/components/Profile.tsx` — `@@ -12,2 +12,2 @@`

```diff
@@ -12,2 +12,2 @@ export function Profile({ user }: Props) {
-  return <span>{user.email.toLowerCase()}</span>
+  return <span>{user.email?.toLowerCase()}</span>
 }
```

#### Change
Guards against `user.email` being undefined before lowercasing, so users with no email on file no longer crash the profile page.

---

### `src/hooks/useUser.ts` — `@@ -5,3 +5,3 @@`

```diff
@@ -5,3 +5,3 @@ export async function useUser(id: string) {
-  const data = await getUser(id)
-  return data
+  const user = await getUser(id)
+  return user
 }
```

#### Change
Renames the local variable from `data` to `user` to clarify what the hook returns; the return shape and callers are unchanged.

---

### Mechanical: import path updates

#### Change
14 call sites updated to import from `lib/date` after the move from `utils/date`. No behavior change.
````
