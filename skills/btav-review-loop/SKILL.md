---
name: btav-review-loop
description: Run a bounded review-and-fix loop over a diff / branch / PR with fresh `btav-review` passes and focused verification. Fix concrete findings locally, stop after two consecutive clean reviews or a loop stop condition, and report review and verification outcomes separately. Use only when explicitly invoked.
argument-hint: "[PR, branch, or range] [spec or plan]"
disable-model-invocation: true
---

# Review loop

Run a fresh reviewer. Fix what is real. Verify affected behavior and re-review with cleared context. Prefer exiting after two consecutive clean fresh reviews, but stop earlier when an explicit loop stop condition is reached. Review agreement and observed verification are separate results.

## What to review

Read [Shared diff selection](../btav-review/references/diff-selection.md) before choosing the source and base. Apply its review-loop anchor rules so every pass includes the full cumulative local changes and non-ignored untracked files.

Before starting, read the PR title and description or the user's framing. Authorial intent matters for distinguishing intentional changes from accidental regression. Also read any spec or plan the user or calling skill supplies, or that the PR links. If you can't read it, stop and ask the user for its text.

This skill fixes code locally. If the user names a PR URL or number, resolve it to a local writable checkout before starting the loop. If you can't access the PR branch locally, stop and ask the user to check out the branch or point you at a writable repo.

Skim mechanical churn once and group it. Don't spend loop budget on lockfiles, generated files, formatter sweeps, or repeated import-path updates unless they are the point of the change.

## Review anchor

Resolve the review anchor once at loop start and keep it fixed for the rest of the loop. Every review and re-review must cover the full cumulative change set against that same anchor.

Use the shared guide's **Review-loop anchor** section to resolve the commit ID and build each diff. A PR uses its actual target branch; every pass also inspects untracked files, including files added by fixes.

Do not review only the latest fix hunk. Do not switch anchors mid-loop.

## Verification

The parent agent runs checks. Reviewers remain read-only under `btav-review`.

- **Choose focused existing checks.** Read applicable repository instructions, manifests, and CI configuration for commands covering the reviewed behavior. Follow required checks; broaden beyond focused checks only when needed to cover the change.
- **Establish a baseline when practical.** Run a relevant check or reproduction before editing to distinguish existing failures from regressions. Attribute a failure only when the evidence supports it; otherwise mark its cause unknown.
- **Verify each behavioral fix.** Rerun affected checks before the next fresh review. Prefer reproducing the reported failure, then observing it pass. For runtime or UI behavior, use a direct reproduction when available and say what unit or mocked tests leave unverified. Add a focused regression test when it locks in the fix using the repository's existing test setup.
- **Keep evidence current.** Record the command or reproduction, observed result, and the cumulative working diff it covered. Later edits affecting that behavior invalidate its verification. `HEAD` alone does not identify uncommitted changes; rerun affected checks before the final report.
- **Handle failures within scope.** Confirmed regressions are actionable even if a reviewer approves. Fix them within the original goal and reset the clean-pass count after edits. Record unrelated or environmental failures without turning the loop into a repair of the whole repository.
- **Report gaps honestly.** A failed check is `failed`; an unavailable or inconclusive check is `incomplete`. If no relevant check can run, finish the bounded reviews and report the gap. Use `not applicable` only when executable verification does not apply, such as a prose-only change, and explain why.

## Core loop

Use fresh review passes. Don't trust your own prior review text as proof that the code is now correct.

### 1. Launch a fresh reviewer

When subagents are available, start a fresh subagent and have it use `btav-review` on the current change set. Otherwise, use a [separate reviewer process](#without-subagents).

Prompt shape:

```text
Use the `btav-review` skill at <path> to review the full cumulative local change set against the fixed commit <review-anchor>. Include the original changes, all fixes made in this loop, staged and unstaged changes, and non-ignored untracked files. Check it against the spec at <absolute paths>. Return only the review.
```

Give the reviewer the original goal, the spec or plan, and minimum necessary context. Pass file paths when the spec is saved locally. Otherwise, such as for a web link or a plan in chat, include its text. Leave the spec sentence out when there is none. Include any departure from the spec that the user approved. Observed check results may be included as evidence. Don't leak your suspected bugs, intended fixes, finding ledger, or prior conclusions into the prompt. Do not edit scoped files while the reviewer is running.

After you have consumed a completed reviewer result, close or release that reviewer subagent before starting another pass when the runtime supports it.

An error, an empty reply, or a reply without a verdict line is not a pass and doesn't count toward the total. Fix the launch if you can and retry it once. If a subagent fails again, use a [separate reviewer process](#without-subagents). If that process also fails twice, treat fresh reviewers as unavailable.

#### Without subagents

Run each reviewer as a separate, non-interactive process of the current tool, with a new session and read-only tools. It counts as a fresh pass, and every other rule in this skill applies to it.

A read-only reviewer can't run Git. Before each pass, write two temporary files outside the checkout: the prompt above plus the path to the diff, and the diff itself. The diff covers everything in the review scope since the review anchor, with non-ignored untracked files shown as additions. Building the diff must not stage files.

In Pi, run this from the repository root:

```bash
pi -p --no-session --no-mcp --tools read,grep,find,ls "$(cat "$prompt_file")" < /dev/null
```

The new process uses Pi's default model. If this session uses a different one, add matching `--provider` and `--model` flags.

#### Without any fresh reviewer

If neither option works, stop and tell the user that `btav-review-loop` requires fresh review passes to preserve cleared-context validation.

If the user explicitly asks to continue anyway, you may run at most one degraded same-agent review/fix pass. After that pass, stop and explicitly say the result was not validated by a fresh reviewer. Degraded passes do not count toward the two-clean-pass exit rule and do not start a degraded loop.

### 2. Parse the findings

Treat these as actionable by default:

- `issue (blocking):`
- `issue (non-blocking):`

Treat these as conditionally actionable:

- `suggestion:` only when it clearly prevents a bug, regression, or concrete convention violation and the fix is locally provable

Treat these as non-fixable by default:

- `nitpick:`
- `question:`
- `praise:`

A clean pass is a review with no actionable findings that does not hit the question-only stop condition. Determine this from the findings section, ignoring file-summary bullets and `praise:` for loop control.

If the review has no findings and ends with:

```text
Verdict: approve — no issues found.
```

that is a clean pass, including when it starts with a file summary or reports no changed files. Do not require the entire review output to match the verdict line.

A review that says it couldn't read the spec is never a clean pass. Fix how you supplied the spec before the next pass. If you can't, stop and report that the change wasn't checked against it.

A review is question-only when it has a `question:` and no actionable findings remain, even if it also has nitpicks or other non-actionable comments. Stop and show the questions to the user before awarding any clean-pass credit.

Keep a compact finding ledger in session notes, not a new repository file. Give each distinct defect a stable ID and track its location, disposition (`open`, `fixed`, `disagreed`, or `deferred`), supporting evidence, and fix attempts. Merge duplicate reports under that ID even when wording or line numbers change. A repeat of the same defect keeps its attempt count; a claimed fix needs current verification and fresh review. Deferred actionable findings remain unresolved.

### 3. Verify before fixing

Don't blindly patch from the review text alone.

For each actionable finding:

- read the referenced file and surrounding code
- trace at least one real call path when correctness depends on reachability
- confirm the finding is real
- drop anything not supported by the code
- merge duplicate findings before editing

False positives are worse than missed nits.

If verification eliminates all actionable findings, do not treat the prior reviewer output as a clean pass. Launch a fresh reviewer pass without making edits.

### 4. Fix the real findings

Apply the smallest correct fix at the ownership boundary where the bug belongs.

Prefer:

- root-cause fixes over symptom-only guards
- preserving expected public behavior unless the change is intentionally breaking
- small local refactors when they make the invariant obvious
- updating or adding the smallest nearby regression test when it directly locks in the fix

Don't create speculative cleanups unrelated to the finding. Never edit the spec to settle a finding. If the spec itself looks wrong, stop and ask the user.

### 5. Verify and re-review

After fixing, run affected checks and update the ledger, then launch a new fresh reviewer pass against the updated diff. Carry confirmed verification failures as open findings; a clean reviewer response does not dismiss them.

Every re-review must use the same review anchor chosen at loop start. Review the full cumulative change set, not only the most recent edits.

Do not start a degraded re-review loop. If you are in degraded mode, stop after the single degraded review/fix pass.

Track consecutive clean passes:

When a calling workflow supplies recovery state for an interrupted loop, retain its fixed anchor, consumed total-pass count, and finding-attempt counts rather than initializing them again. Retain clean-pass credit only when the reviewed state is confirmed unchanged. If recovery state is uncertain, stop and report the gap; do not invent remaining budget. A terminal stop is not automatically a new loop. The initial values below apply to a new attempt.

- initialize clean-pass count to `0` before the first review
- actionable findings found: reset clean-pass count to `0`
- any edits to the reviewed change set: reset clean-pass count to `0`
- clean pass: increment clean-pass count by `1`
- initialize total-pass count to `0` before the first review
- every completed fresh review, including the initial review, increments total-pass count by `1`

After each pass, apply the stop conditions before making fixes or launching another reviewer. If pass six is the second consecutive clean pass, count it as a clean review outcome. At six consumed passes, never launch another reviewer, including on resume. If none of the stop conditions applies and the clean-pass count is `1`, launch the next reviewer without making edits.

## Stop conditions

Stop the loop when any of these is true:

- two consecutive fresh review passes are clean
- total review passes reach `6`
- fresh reviewers are unavailable and the user hasn't asked for a degraded pass
- a single degraded review/fix pass has completed
- the latest review is question-only
- the spec can't be read, or it looks wrong and needs the user's decision
- the remaining findings can't be verified from the code with reasonable confidence
- the same finding survives two fix attempts without a clear next move
- a confirmed verification failure cannot be fixed within the task's scope or available environment

When stopping due to uncertainty, show the unresolved findings and what blocked resolution.

If the loop stops in degraded mode, explicitly say the review was not validated by a fresh reviewer.

Two clean reviews establish only the review outcome. Report verified success only after two consecutive clean fresh reviews, with no unresolved actionable findings and either passing verification of the final working diff or an explanation that verification is not applicable. Reaching the pass limit without two clean reviews is not success; failed or missing verification also prevents verified success.

## Output

During the loop:

- briefly summarize what the latest review found
- briefly summarize what you fixed
- briefly note whether the clean-pass counter is `0`, `1`, or `2`
- note relevant check results or verification gaps when they change

At the end:

- summarize the fixes made
- state the review outcome: two clean fresh passes, unresolved findings/questions, pass limit reached, fresh reviewers unavailable, or degraded review
- state verification separately: `passed`, `failed`, `incomplete`, or `not applicable`, with commands or reproductions, observed results, and remaining gaps
- show unresolved findings and their stable IDs when resolution is needed; keep the internal ledger and rejected findings out of the report
- don't print scratchpad reasoning

## Safety rules

- Do not stage files.
- Do not create commits.
- Do not amend commits.
- Do not push.
- Do not open, edit, comment on, approve, merge, or close PRs or issues.
- Do not change GitHub state in any way.
- The user will handle commits manually.

## What NOT to do

- Don't trust a single review pass as final proof.
- Don't use stale findings after the code has changed; re-review from fresh context.
- Don't keep looping on praise or subjective stylistic comments.
- Don't treat reviewer approval as proof that the behavior works or that checks passed.
