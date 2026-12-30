# skills

btav's AI coding workflows.

Works on Claude (`/skill-name`), Antigravity (`/skill-name`), Codex (`$skill-name`), and Pi (`/skill:skill-name`).

## Install

```bash
git clone https://github.com/btav/skills.git
cd skills
./install.sh
```

Flags: `--target claude|codex|pi|agy|all` (default `all`), `--force`, `--no-prune`, `--dry-run`, `-h`.

Install prunes stale `btav-*` symlinks by default; pass `--no-prune` to keep them.

`./uninstall.sh` removes every link this repo installed. Same `--target` and `--dry-run`
flags.

## Skills

- `btav-plan` — Make a short implementation plan and optionally save it to Obsidian
- `btav-spec` — Develop a product spec with the user, then a connected technical design
- `btav-deliver` — Implement a ready plan or paired specs, verify acceptance, and review the local changes
- `btav-commit-msg` — Draft a short Conventional Commit subject
- `btav-pr-body` — Draft a problem-first PR body with available verification evidence
- `btav-diff` — Walk a diff hunk-by-hunk
- `btav-review` — Summarize every changed file, then review code with clear locations, problems, and fixes; add a spec or plan to check against it
- `btav-investigate` — Root-cause analysis with ranked hypotheses and evidence
- `btav-unslop` — Rewrite prose to be simpler, preserve tone, and remove AI tells
- `btav-plain` — Check a document against the four ISO 24495-1 plain language principles
- `btav-review-loop` — Review, fix, and run focused checks, reporting review and verification separately
- `btav-how` — Explain how a subsystem works, anchored to `file:line`
- `btav-why` — Dig up why code is the way it is from git and PR history
- `btav-blast` — Map affected callers, contracts, and stale assumptions beyond the diff
- `btav-bro` — Restate the last message in plain language
- `btav-handoff` — Write a note so a fresh session or another tool can continue the work
- `btav-mode` — Session mode that routes tasks to the matching skill above

All are explicit-invocation only — they don't auto-fire on adjacent phrasings, `btav-mode` included.

## `btav-mode`

Pass the task with the invocation so the mode can route it in the same turn:

- Claude: `/btav-mode <task>`
- Antigravity: `/btav-mode <task>`
- Codex: `$btav-mode <task>`
- Pi: `/skill:btav-mode <task>`

For repo-wide behavior, load `btav-mode` through the repository's `AGENTS.md` or equivalent global instructions. Only rely on a bare invocation persisting across later turns when the runtime supports it.

## Plan, specify, and deliver

Use `btav-plan` for a quick implementation plan. Use `btav-spec` when you want to agree on product behavior and write a technical design. `btav-deliver` can build from either.

| Harness | Plan | Specify | Deliver or resume |
|---|---|---|---|
| Claude | `/btav-plan <request>` | `/btav-spec <request>` | `/btav-deliver <plan-file-or-spec-directory>` |
| Antigravity | `/btav-plan <request>` | `/btav-spec <request>` | `/btav-deliver <plan-file-or-spec-directory>` |
| Codex | `$btav-plan <request>` | `$btav-spec <request>` | `$btav-deliver <plan-file-or-spec-directory>` |
| Pi | `/skill:btav-plan <request>` | `/skill:btav-spec <request>` | `/skill:btav-deliver <plan-file-or-spec-directory>` |

For a plan in the current conversation, invoke `btav-deliver` with a reference such as `use the plan above`. Delivery builds the change, runs checks, reviews the changes, and drafts PR text. Repeat the invocation with the same input to resume. It starts a new branch if you are on the default one, and leaves the changes uncommitted unless you ask, as in `deliver this and open a PR`. You handle merging and deployment.

`btav-deliver` and `btav-review-loop` need a fresh reviewer for each pass. They use subagents when the tool has them. Pi has none built in, so each reviewer runs as a separate `pi -p` process. That needs no extra package, but it needs Pi 1.0.4 or later with a model provider set up.

### Store plans and specs in Obsidian

Export the absolute path to your local vault folder in `~/.zshenv` and launch your coding tool from a new Zsh session. If your `~/.zshenv` sources `~/.zshenv.local`, you can put the export there.

```zsh
export OBSIDIAN_VAULT_PATH="$HOME/path/to/My Vault"
```

Plans save as `plan.md` and specs as `product.md` and `tech.md` under `$OBSIDIAN_VAULT_PATH/btav/<project>/<change>/`. An explicit destination takes precedence. With the variable unset, plans stay in chat and specs follow the project's convention, defaulting to `docs/specs/<change>/`. `btav-deliver` saves its progress as `progress.md` in the same vault folder, or inside `.git` when the vault is unset or can't be written.

To deliver a plan or specs saved in Obsidian, start in the target checkout and pass the absolute plan file or spec directory to `btav-deliver`. Quote a path containing spaces.

## License

[MIT](LICENSE), except for `skills/btav-unslop/references/tropes.md`. That file is adapted from [tropes.fyi](https://tropes.fyi) by [ossama.is](https://ossama.is) and is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
