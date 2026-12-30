---
name: btav-investigate
description: Given a symptom (error, stack trace, failing test, unexpected behavior), trace relevant code paths and produce a structured root-cause analysis with ranked hypotheses and evidence. Use only when explicitly invoked.
argument-hint: "<symptom>"
disable-model-invocation: true
---

# Investigate

Trace the problem. Reproduce it when you can. Rank hypotheses. Show evidence. Stop before fixing.

## Input

The user provides a **symptom** — one or more of:

- An error message or stack trace
- A failing test name or output
- A description of unexpected behavior ("X returns Y instead of Z")
- A regression ("this worked before commit abc123")

If the symptom is ambiguous or missing, ask one short clarifying question before investigating.

## How to investigate

1. **Trace the path.** Starting from the symptom (error site, test assertion, user-facing behavior), read the relevant source files and trace the execution path backward. Follow imports, callers, and data flow — not just the crash site.

2. **Scope aggressively.** Read only what the evidence trail demands. Don't scan the whole repo. If a path dead-ends (code is unreachable, unrelated to the symptom), abandon it and say so.

3. **Reproduce it when you can.** Run the failing test, an existing test that covers the symptom, or a command the user supplied. Read what it does first: skip anything that could overwrite tracked files or existing data, or reach a production system, and say why you skipped it. If nothing existing covers the symptom, or you had to skip what does, write a throwaway script in a temporary folder outside the checkout that runs the project's code and shows the exact symptom, under the same limits. Don't edit files in the checkout, install dependencies, or change configuration to get it running.

4. **Collect evidence.** Replace passwords, tokens, keys, and personal data with `<REDACTED>` in anything you quote. Every claim in your output must reference a specific `file:line`, a command and its observed output, or another concrete observation (e.g. "the env var is unset in the test harness"). No hand-waving.

5. **Generate hypotheses and test them.** Rank by likelihood given the evidence you found. You're allowed to have one hypothesis. You're allowed to be wrong — but flag your confidence honestly. Give each one a prediction: something you would see if it is the cause and wouldn't see otherwise. When step 3's limits allow it, run that check, changing one thing at a time, and report what happened.

6. **Stop before fixing.** Don't write patches or refactor. The user decides what to do with your analysis.

## Output format

````
## Symptom
<1–2 sentences restating the problem in precise terms>

## Evidence trail
- `path/to/file.ext:42` — <what you observed and why it matters>
- `path/to/other.ext:17` — <what you observed>
- `<command or throwaway script path>` — <the observed result, or why you couldn't run it>
- …

## Hypotheses

### 1. <short name> (confidence: high | medium | low | refuted)
<2–3 sentences explaining the mechanism — how this cause produces the observed symptom.>

Prediction: <if this is the cause, this check shows this result> (confirmed | refuted | untested)

Evidence for:
- <bullet referencing a trail entry above>

Evidence against / unknown:
- <bullet, or "none">

### 2. <short name> (confidence: …)
…

## Suggested next steps
- <1–3 bullets: what to check, test, or instrument to confirm/eliminate hypotheses>
````

## Rules

- **Evidence trail is mandatory.** No hypothesis without at least one `file:line` or concrete observation supporting it. If you can't find evidence, say "I couldn't trace this further because…" and stop.
- **Rank hypotheses by likelihood**, most likely first. One hypothesis is fine — don't invent alternatives for symmetry.
- **A failure you saw outranks one you inferred.** If you couldn't reproduce the symptom, say so under "Evidence against / unknown". Reproducing the symptom doesn't prove its cause; tie the output to the mechanism.
- **Confidence is honest.** `high` = its prediction was confirmed, or the code allows no other explanation. `medium` = plausible but you'd want to verify one thing. `low` = possible but speculative. If a check rules a hypothesis out, write `refuted` instead and list it last.
- **Cap at 3 hypotheses.** If you have more, you haven't scoped enough — re-read the evidence and prune.
- **Don't read more than ~10 files** without finding signal. If the trail goes cold, report what you found and what you'd need (logs, runtime state, repro steps) to continue.
- **Wrap every code reference in backticks** — file paths, function names, variables, line numbers.
- **"Suggested next steps" are verification actions**, not fixes. "Add a log at `X:42` to confirm `user` is null at that point" — not "add a null check."

## What NOT to do

- Don't write patches or suggest code changes. The output is *analysis*, not *fix*.
- Don't run project code beyond the reproduction and prediction checks: no full builds, linters, or unrelated test suites. Read-only inspection such as `git log` is fine.
- Don't speculate beyond what the code shows. If the bug requires runtime state you can't see (env vars, DB contents, race timing), say so in "Evidence against / unknown."
- Don't pad. If the root cause is obvious from a 2-entry evidence trail and one hypothesis, that's a valid (short) output.
- Don't blame external dependencies without evidence. "Maybe it's a bug in React" is not a hypothesis unless you can point at a known issue.

## Style rules

- **No emojis.** No preamble. No "Generated with Claude" footer.
- **Show paths, not prose.** The evidence trail is the spine — hypotheses just connect the dots.
- **One mechanism per hypothesis.** If you're describing two different failure modes, they're two hypotheses.
- **Plain language in hypotheses.** The reader is a developer who knows the codebase — don't over-explain language features. Do explain non-obvious interactions between components.

## Worked example

Input: "Our `/api/users/:id` endpoint returns 500 in production but works locally. Started after last Friday's deploy."

Output:

````
## Symptom
`GET /api/users/:id` returns HTTP 500 in production. Works locally. Regressed after the deploy on 2024-01-12.

## Evidence trail
- `src/api/users.ts:38` — `getUser()` calls `db.query()` with `{ timeout: config.DB_TIMEOUT }`.
- `src/config.ts:12` — `DB_TIMEOUT` reads from `process.env.DB_TIMEOUT`, falls back to `5000`.
- `infra/prod.env:7` — `DB_TIMEOUT=5s` (string, not a number).
- `src/db/client.ts:55` — `query()` passes `timeout` to the pg driver unchanged, so production sends the string `5s`.
- `git log --oneline -5` — commit `a3f9c12` (Friday) added `DB_TIMEOUT` to `prod.env` for the first time.

## Hypotheses

### 1. The pg driver rejects the string timeout set in production (confidence: medium)
`prod.env` sets `DB_TIMEOUT=5s`, `config.ts:12` reads it without converting it, and `db/client.ts:55` hands it to the driver. If the driver needs a number, every query fails. Locally the variable is unset, so the numeric fallback `5000` is used.

Prediction: the production error log shows a timeout type error raised from `db/client.ts:55` (untested)

Evidence for:
- `prod.env:7` contains `5s` (string with unit suffix)
- `config.ts:12` has no numeric coercion
- `a3f9c12` introduced the value in the deploy that started the failures

Evidence against / unknown:
- Not reproduced: a local run would need a database this checkout doesn't have.
- The driver's handling of a string timeout wasn't checked: its package isn't installed in this checkout.

## Suggested next steps
- Check the production error log for the exception raised at `db/client.ts:55`.
- Read the `timeout` handling in the pg driver version production uses: whether it accepts `5s` or requires a number of milliseconds.
````
