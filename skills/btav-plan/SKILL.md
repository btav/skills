---
name: btav-plan
description: Make a short, repository-grounded implementation plan for one change. Save it to Obsidian when configured. Use only when explicitly invoked.
disable-model-invocation: true
---

# Plan a change

Invoked via `/btav-plan` in Claude, `$btav-plan` in Codex, or `/skill:btav-plan` in Pi. If the change is missing, ask what to plan.

Read applicable repository instructions and inspect the relevant code and checks. Give the goal and recommend the smallest approach that fits the existing code. Briefly explain why it fits, name the relevant entry point or module, and order the steps by dependency. Distinguish existing code from proposed changes. Ask a focused question before settling the approach when the answer would materially change the plan.

Name a specific test, command, or manual scenario and the expected result. Label any test that needs to be added as proposed. Keep the plan short. Use `btav-spec` when the user wants paired specs and the `btav-deliver` handoff.

Read [Planning artifacts](../btav-spec/references/artifact-storage.md). Save the plan as `plan.md` when the user supplies a destination or the Obsidian vault is configured and writable. Include the plan in the reply and give its saved path when applicable. The user can hand the saved file or the plan in chat to `btav-deliver`. Stop after planning.
