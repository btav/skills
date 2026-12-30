---
name: btav-deliver
description: Implement one change from a ready plan or paired product and tech specs, verify acceptance, run bounded review, and hand back local changes, or commit and open a PR when asked. Use only when explicitly invoked.
argument-hint: "<plan file or spec directory>"
disable-model-invocation: true
---

# Deliver a specified change

Takes a plan file, spec directory, or an explicit reference to a plan supplied in conversation. Repeating the invocation with the same input resumes the task after inspecting actual repository state.

Own the sequence from the ready plan or specs to verified local changes. Use the existing harness to execute it. This workflow authorizes its documented helper skills as stages; their report-and-stop rules end the stage, then control returns here. Read helpers from this skill's sibling directory and announce their use. Preserve their review, verification, and action boundaries.

## Establish the task

Resolve supplied paths to absolute paths from the invocation directory. A Markdown plan may have any filename. A directory with `product.md` or `tech.md` selects the paired-spec workflow and requires both files. Otherwise, a directory with `plan.md` selects that plan. To deliver a plan alongside specs, pass its file explicitly. If the input is missing or ambiguous, ask which plan or specs to use.

Plans and specs may live outside the checkout, including in Obsidian. Run Git and implementation commands from the target checkout. Use any recorded project information to check that the input belongs there. If the checkout cannot be identified or the input conflicts with the current checkout, ask which checkout to use.

Read applicable repository instructions, the selected plan or both specs, and the relevant code. For a plan, require a clear goal, an implementable approach, and a concrete expected result you can verify. Resolve repository facts and routine implementation details from the code. Ask about decisions that materially change scope, behavior, or architecture before editing. For paired specs, require confirmed product decisions, a complete technical design, and observable acceptance criteria. Materially incomplete paired specs go back through `btav-spec`. Invoking delivery with ready input is the handoff; do not request redundant approval or silently create requirements.

If native plan mode or current permissions prohibit implementation, present the intended work and prerequisites in conversation, then stop. Do not change modes, write a task record, or claim delivery started.

Require a Git checkout and a valid review base. Read [Shared diff selection](../btav-review/references/diff-selection.md), resolve the anchor before implementation, and save its commit ID. Inventory committed task changes and staged, unstaged, and non-ignored untracked files. Preserve unrelated work. If existing work cannot be separated from the task, clarify the scope before editing; never stash, reset, or discard it to obtain a clean checkout.

Check that the approach still fits the current repository. Explain stale assumptions and resolve material departures with the user before editing. Record small implementation adjustments and their rationale.

Check that this session can launch fresh reviewers before editing code, either as subagents or as the separate process described in [btav-review-loop](../btav-review-loop/SKILL.md). If neither is available, report that prerequisite and stop before implementation.

If the default branch is checked out, create and switch to a new branch before editing, named the way the repository names its branches. Uncommitted work comes along unchanged. Stay on any other branch, and follow the user or repository instructions if they say where to work.

Read [Progress and recovery](references/progress.md), then load or create the task record. If no location can be written, report that no resume record was saved and continue.

## Implement and verify

Discover setup, check commands, and required validation from repository instructions, manifests, and CI. Report missing prerequisites specifically. Do not invent a passing substitute for an unavailable check or turn this task into unrelated infrastructure work.

Implement the agreed approach in verifiable units. For a bug, establish a failing reproduction before editing when practical; otherwise state the baseline gap. Run acceptance scenarios and required checks, adding focused tests where needed to establish the requested behavior. A test's existence does not establish that it ran or passed.

Keep a requirement-by-requirement acceptance record tied to the final code: check or reproduction, result, relevant version/diff, and limits. Use `passed`, `failed`, `incomplete`, or `not applicable` with a reason. Use direct runtime or UI evidence when the requirement depends on it; explain what unit or mocked checks leave unverified. Acceptance criteria must not be weakened simply to make checks pass.

Investigate and fix failures within scope. Stop with evidence when a material decision, unavailable environment, or an unverified mechanism prevents progress. Repeatedly running an unchanged failing check is not progress; after two unsuccessful attempts at the same defect without a supported next move, report the blocker.

## Review the cumulative change

Read and apply [btav-review-loop](../btav-review-loop/SKILL.md), supplying the original intent, the ready plan or specs for each reviewer to check against, departures the user approved, the fixed anchor, explicit task scope, and current verification evidence. Keep unrelated work outside that explicit scope while including all task changes, including untracked additions. The shared diff-selection guide honors a caller's explicit scope.

Preserve the helper's fresh-reviewer requirement, six-pass cap, two-attempt finding limit, and stop conditions. Do not restart an exhausted or unsuccessful loop just to obtain approval. If fresh reviewers are unavailable, follow the helper's stop behavior; do not substitute self-review and report fresh validation.

After review fixes, refresh affected acceptance checks and required checks on the resulting code. Any further code edits invalidate affected verification and the prior review outcome; obtain current verification and review within the remaining loop budget, or stop with the gap. Approval cannot dismiss a confirmed failure.

## Handoff

Success requires satisfied acceptance criteria, passing required checks, and successful completion of the review loop with no unresolved actionable findings. Explain genuinely inapplicable verification; missing or failed evidence prevents verified success. Report review and verification separately.

Once delivery has started, update local progress at stage boundaries and whenever stopping and writes are permitted. Finish with the change summary, acceptance results, observed checks, review outcome, unresolved items, and next action. For a successful task, apply [btav-pr-body](../btav-pr-body/SKILL.md) to the same explicit task scope and available final evidence; include its draft as the PR-text portion of the handoff. Its standalone output format applies inside that portion.

Leave all changes local unless the user's request asks to commit, push, or open a PR. When it does, wait until the task succeeds, then follow **Committing and publishing** in [btav-mode](../btav-mode/SKILL.md), using the PR draft above. Commit only this task's changes. If the task did not succeed, leave the changes uncommitted and say why.

Do not amend existing commits, merge, or deploy. Do not modify global harness settings or install skills as part of delivering a task.
