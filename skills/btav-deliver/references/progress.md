# Local progress and recovery

Keep execution notes outside the reviewed diff. Save the record at the first of these that can be written:

1. When `OBSIDIAN_VAULT_PATH` is set, `progress.md` in the project and change folder described in [Planning artifacts](../../btav-spec/references/artifact-storage.md). Use that guide only to find the folder. This record also needs the absolute paths listed below, so its rule about naming the project doesn't apply here.
2. The path printed by `git rev-parse --git-path btav/<change>/progress.md` in the target repository. Do not assume `.git` is a directory; some tools block writes there.

Use a short task key based on the spec directory, plan path, or goal of a plan supplied in conversation. Before reusing a record, check the recorded checkout, the recorded absolute path or plan, and its scope. Choose a distinct key for a collision rather than overwriting another task.

## Record

Use concise Markdown rather than introducing a database or runner. Include:

- Absolute checkout path, and the absolute spec directory or plan file, readiness, and the content or hashes used for this attempt. For a plan supplied in conversation, keep the agreed plan text in the local record so it can be identified on resume.
- Branch, starting revision, fixed review-anchor commit, task scope, and the inventory of pre-existing changes that must be preserved.
- Current stage: prerequisites, implementation, acceptance, review, or handoff; and whether active, stopped, or complete.
- Completed steps, remaining work, justified design adjustments, departures from the plan or specs that the user approved, and unresolved decisions.
- Acceptance labels with check commands/reproductions, actual outcomes, code identity, and limitations. Identify uncommitted code using a diff or content snapshot that includes relevant untracked additions; `HEAD` alone is insufficient.
- Review outcome, completed pass count, available clean-pass/finding-attempt counts, unresolved findings, follow-ups, settled questions with their sources, and any terminal stop reason. Keep the review loop's detailed finding ledger in session notes as it requires; summarize recovery-critical results here.
- The next action and any environment requirements.

Update at stage boundaries and when stopping. This is advisory recovery context, not an atomic job ledger or proof of execution. A crash can occur before an update.

## Resume

Look for a record in both locations, in every change folder for this project, because a collision may have changed the key. Use the latest one that matches this checkout and task. Read the plan or specs, Git status, relevant code, and that record. Compare actual state with saved observations. Reuse the fixed anchor when still valid; if missing or incompatible, report the problem instead of silently selecting a new base. Never restore or discard working changes from the record.

Changed plans or specs require checking that implementation and acceptance still match. Resolve material product or architecture changes with the user before resuming implementation. Changed code invalidates affected checks and review results. Inspect the final code before trusting a saved completion claim; rerun affected checks when identity or evidence is uncertain.

An interrupted review is not a clean pass. Supply known consumed counts, finding attempts, follow-ups, and settled questions when continuing the review loop; retain limits and reset clean-pass credit when the reviewed state is uncertain. If counts cannot be recovered safely, stop and explain the uncertainty rather than inventing unused budget. A prior terminal stop stays stopped until the user resolves it or explicitly authorizes a new attempt; a repeated invocation alone does not erase an exhausted budget.
