---
name: btav-handoff
description: Write a short, dated note so a fresh session or another coding tool can continue the current work. Use only when explicitly invoked.
argument-hint: "[what the next session will do]"
disable-model-invocation: true
---

# Hand off the work

Write a note that lets a session with none of this conversation continue the work. Save it, print where it is, and stop.

If the user says what the next session will do, include only what that work needs. If the conversation has no work to continue, say so in one line and stop.

## Gather the state

Check the repository instead of relying on memory: the absolute checkout path, branch, `HEAD` commit, and `git status --short`. Reading is enough; don't run builds or tests for the note.

## Write the note

````
# Handoff: <task>
Written <YYYY-MM-DD HH:MM timezone>. Check the branch, files, and PRs before relying on this note; they may have changed.

## Goal
<what the user wants, and how to tell it is done>

## State
- <checkout path, branch, commit, and uncommitted files, separating this task's changes from unrelated ones>
- <what is finished, and the check that showed it works>
- <what is unfinished or unverified>

## Decisions
- <the choice and its reason; mark which ones the user made>

## Tried and ruled out
- <the approach and what went wrong>

## Next step
<the first concrete action, then what follows, and the btav skill to use if one fits>

## Open questions
- <what the user still has to decide>

## References
- <absolute paths and URLs>
````

- Omit a section that would be empty.
- Link to plans, specs, diffs, PRs, and `btav-deliver` progress records instead of copying them. Copy a decision only when it exists nowhere but this conversation.
- Say a check passed only if this session saw it pass on the current code. Otherwise list it as unverified.
- Carry over limits the user set, such as "don't push". Permission given in this session doesn't transfer, so don't present it as permission for the next one.
- Replace passwords, tokens, keys, and personal data with `<REDACTED>`, and say where the next session can get the value.

## Save it

Use the destination the user names. Otherwise use the first of these that works:

1. When `OBSIDIAN_VAULT_PATH` is set, the project and change folder described in [Planning artifacts](../btav-spec/references/artifact-storage.md), beside any plan or specs for the same work.
2. In a Git repository, the folder printed by `git rev-parse --git-path btav/handoffs`, which stays out of the diff.
3. A private folder in the system temporary directory, such as one created with `mktemp -d`. Say that it may be cleared.
4. The chat, labeled as unsaved.

Name the file `handoff-<YYYY-MM-DD-HHMM>.md`, adding a short slug outside a change folder. Never overwrite an existing note. If a location is blocked, say which one and why, then try the next.

## Output

When saved to a file, print its absolute path, then a prompt to paste into the next session:

```text
Read <absolute path> and continue from its next step.
```

Otherwise, print the note in chat, labeled as unsaved, so the user can paste it into the next session.

Don't start the next step, commit, or push.
