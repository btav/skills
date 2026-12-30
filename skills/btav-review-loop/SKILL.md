---
name: btav-review-loop
description: Run a bounded review-and-fix loop over a diff / branch / PR with fresh `btav-review` passes and focused verification. Fix concrete findings locally, stop after two consecutive clean reviews or a loop stop condition, and report review and verification outcomes separately. Use only when explicitly invoked.
argument-hint: "[PR, branch, or range] [spec or plan]"
disable-model-invocation: true
---

# Review loop

Run a fresh reviewer, fix what is real, verify it, and review again with cleared context. The goal is two consecutive clean reviews within six passes. Reviewer agreement and observed verification are separate results; neither proves the other.

## What to review

Read [Shared diff selection](../btav-review/references/diff-selection.md) before choosing the source and base. Follow its **Review-loop anchor** section: resolve the anchor commit once, keep it for the whole loop, and have every pass cover the full cumulative change set, including untracked files and earlier fixes.

Read the PR title and description or the user's framing first, plus any spec or plan the user or calling skill supplies, or that the PR links. If you can't read the spec, stop and ask the user for its text. Intent is what separates a deliberate change from an accidental regression.

This skill fixes code locally. If the user names a PR, resolve it to a local writable checkout first. If you can't, stop and ask the user to check out the branch.

Skim lockfiles, generated files, formatter sweeps, and repeated import updates once. Don't spend passes on them unless they are the point of the change.

## Verification

You run the checks. Reviewers stay read-only under `btav-review`.

- **Choose focused existing checks.** Read repository instructions, manifests, and CI configuration for commands covering the reviewed behavior. Run the required ones; broaden only when needed to cover the change.
- **Establish a baseline when practical.** Run a relevant check before editing to separate existing failures from regressions. If the evidence doesn't show the cause, call it unknown.
- **Verify each behavioral fix** before the next review. Prefer reproducing the failure, then watching it pass. For runtime or UI behavior, reproduce it directly when you can, and say what unit or mocked tests leave unverified.
- **Keep evidence current.** Record the command, its result, and the working diff it covered. Later edits to that behavior invalidate it, and `HEAD` alone doesn't identify uncommitted changes. Rerun affected checks before the final report.
- **Handle failures within scope.** A confirmed regression is actionable even if a reviewer approves. Record unrelated or environmental failures without repairing the whole repository.
- **Report gaps honestly.** A failed check is `failed`; an unavailable or inconclusive one is `incomplete`. If no relevant check can run, finish the reviews and report the gap. Use `not applicable` only when executable checks don't apply to the change, such as a prose-only change, and say why.

## Core loop

### 1. Launch a fresh reviewer

Start a fresh subagent and have it use `btav-review` on the current change set. If the tool has no subagents, use a [separate reviewer process](#without-subagents).

```text
Use the `btav-review` skill at <path> to review the full cumulative local change set against the fixed commit <review-anchor>. Include the original changes, all fixes made in this loop, staged and unstaged changes, and non-ignored untracked files. Check it against the spec at <absolute paths>. Return only the review.
```

Give the reviewer:

- the original goal
- the task scope, when the user or calling skill sets one, naming any unrelated local work to leave out
- the spec or plan: file paths when it is saved locally, otherwise its text, such as for a web link or a plan in chat. Leave the spec sentence out when there is none
- departures from the spec that the user approved, and settled questions with their sources
- observed check results, if useful

Don't pass on suspected bugs, intended fixes, the ledger, or earlier conclusions. Don't edit scoped files while the reviewer runs. Close a finished reviewer before starting another when the runtime supports it.

An error, an empty reply, or a reply without a verdict line is not a pass and doesn't count toward the total. Fix the launch if you can and retry once. If a subagent fails again, use a separate process. If that also fails twice, treat fresh reviewers as unavailable.

#### Without subagents

Run each reviewer as a separate, non-interactive process of the current tool, with a new session and read-only tools. It counts as a fresh pass.

A read-only reviewer can't run Git. Before each pass, write two temporary files outside the checkout: the prompt above plus the path to the diff, and the diff itself. The diff covers everything in the review scope since the review anchor, with non-ignored untracked files shown as additions. Building the diff must not stage files.

In Pi, run this from the repository root:

```bash
pi -p --no-session --no-mcp --tools read,grep,find,ls "$(cat "$prompt_file")" < /dev/null
```

The new process uses Pi's default model. If this session uses a different one, add matching `--provider` and `--model` flags.

#### Without any fresh reviewer

Stop and tell the user that this skill needs fresh reviewers. If they explicitly ask to continue anyway, run at most one same-agent review and fix pass, then stop and say that no fresh reviewer validated the result. That pass never counts as clean.

### 2. Sort the review

**Findings.** In passes 1 to 3, every `issue` is actionable, blocking or not. A `suggestion:` is actionable only when it clearly prevents a bug, regression, or convention violation and the fix is locally provable. From pass 4 on, only `issue (blocking):` and confirmed verification failures are actionable; list the rest as follow-ups. Never act on `nitpick:` or `praise:`.

**Questions.** Look for the answer in the code, the spec, the PR, and what the user has already said.

- **Answered:** note the source. Your own judgment is not a source, and the changed code can't show that a change was intended. If the answer shows a defect, decide whether it is blocking and sort it with the findings above; otherwise the question is settled.
- **Not answered, and the answer could change the code:** the question is open. Fix any actionable findings first, then stop and ask.
- **Not answered, but no answer would change the code:** list it as a follow-up.

A **clean pass** has no actionable findings and no open questions. Follow-ups, settled questions, and the file summary don't affect it.

A review that says it couldn't read the spec is never a clean pass. Fix how you supplied the spec before the next pass. If you can't, stop and report that the change wasn't checked against it.

Keep a short ledger in session notes, not a repository file. Give each distinct defect a stable ID with its location, status (`open`, `fixed`, `disagreed`, or `deferred`), evidence, and fix attempts. Merge repeat reports under the same ID, even when the wording or line numbers change, and keep the attempt count.

### 3. Confirm before fixing

For each actionable finding, and each `issue` you will list as a follow-up, read the file and surrounding code, trace at least one real call path when correctness depends on reachability, and drop anything the code doesn't support. False positives are worse than missed nits.

If that removes every actionable finding, the pass still isn't clean. Unless a [stop condition](#stop-conditions) applies, launch another reviewer without editing.

### 4. Fix the real findings

Check the [stop conditions](#stop-conditions) before editing. After pass 6, report the findings instead of fixing them, because no reviewer would see the fix.

Apply the smallest correct fix where the bug belongs. Prefer root causes over symptom guards, and preserve public behavior unless the change is meant to break it. Add the smallest nearby regression test when it locks in the fix using the repository's existing test setup. Leave unrelated cleanup alone.

Never edit the spec to settle a finding. If the spec itself looks wrong, stop and ask the user.

### 5. Verify and repeat

Run affected checks, update the ledger, and check the stop conditions again before launching another reviewer. Count as you go:

- **Total passes:** add 1 for every completed fresh review, including the first.
- **Clean passes in a row:** add 1 for a clean pass. Reset to 0 after any pass that isn't clean, and after any edit to the reviewed change set.

After one clean pass, launch the next reviewer without editing.

When a calling skill supplies recovery state for an interrupted loop, keep its anchor, total passes, fix attempts, follow-ups, and settled questions. Keep clean-pass credit only when the reviewed state is confirmed unchanged. If the recovery state itself, such as the pass count, is uncertain, stop and report the gap instead of inventing remaining budget. A loop that already stopped doesn't restart on its own.

## Stop conditions

Stop when any of these is true:

- two consecutive fresh reviews are clean, including when the second is pass 6
- six passes are used, including across a resume
- no fresh reviewer is available and the user hasn't asked for a same-agent pass, or that single pass is done
- an open question remains after the actionable findings are fixed
- the spec can't be read and you can't supply it another way, or it looks wrong and needs the user's decision
- the remaining findings can't be confirmed from the code with reasonable confidence
- the same finding survives two fix attempts without a clear next move
- a confirmed verification failure can't be fixed within the task's scope or environment

Report verified success only after two consecutive clean fresh reviews, with no unresolved actionable findings and either passing verification of the final diff or a reason it doesn't apply.

## Output

During the loop, briefly say what each review found, what you fixed, the clean-pass count, and any change in check results.

At the end, report:

- the fixes made, naming any that no reviewer has seen
- the review outcome: two clean passes, unresolved findings, open questions, pass limit reached, or no fresh reviewer
- verification separately: `passed`, `failed`, `incomplete`, or `not applicable`, with commands, results, and gaps
- unresolved findings with their IDs, and what blocked them
- follow-ups you didn't fix, and settled questions with their sources

Keep the ledger, rejected findings, and scratch reasoning out of the report.

## Safety rules

Change local files only. Don't stage, commit, amend, or push, and don't change anything on GitHub. The user handles commits.
