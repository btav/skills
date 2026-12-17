# skills

btav's AI coding workflows.

Works on Claude (`/skill-name`), Codex (`$skill-name`), and Pi (`/skill:skill-name`).

## Install

```bash
git clone <repo> skills
cd skills
./install.sh
```

Flags: `--target claude|codex|pi|all` (default `all`), `--force`, `--no-prune`, `--dry-run`, `-h`.

Install prunes stale `btav-*` symlinks by default; pass `--no-prune` to keep them.

`./uninstall.sh` removes every link this repo installed. Same `--target` and `--dry-run`
flags.

## Skills

- `btav-plan` — Make a short implementation plan and optionally save it to Obsidian
- `btav-spec` — Develop a product spec with the user, then a connected technical design
- `btav-deliver` — Implement ready specs, verify acceptance, review, and hand back local changes
- `btav-commit-msg` — Draft a short Conventional Commit subject
- `btav-pr-body` — Draft a problem-first PR body with available verification evidence
- `btav-diff` — Walk a diff hunk-by-hunk
- `btav-review` — Summarize every changed file, then review code with clear locations, problems, and fixes
- `btav-investigate` — Root-cause analysis with ranked hypotheses and evidence
- `btav-unslop` — Rewrite prose to be simpler, preserve tone, and remove AI tells
- `btav-plain` — Check a document against the four ISO 24495-1 plain language principles
- `btav-review-loop` — Review, fix, and run focused checks, reporting review and verification separately
- `btav-how` — Explain how a subsystem works, anchored to `file:line`
- `btav-why` — Dig up why code is the way it is from git and PR history
- `btav-blast` — Map affected callers, contracts, and stale assumptions beyond the diff
- `btav-bro` — Restate the last message in plain language
- `btav-mode` — Session mode that routes tasks to the matching skill above

All are explicit-invocation only — they don't auto-fire on adjacent phrasings, `btav-mode` included.

## `btav-mode`

Pass the task with the invocation so the mode can route it in the same turn:

- Claude: `/btav-mode <task>`
- Codex: `$btav-mode <task>`
- Pi: `/skill:btav-mode <task>`

For repo-wide behavior, load `btav-mode` through the repository's `AGENTS.md` or equivalent global instructions. Only rely on a bare invocation persisting across later turns when the runtime supports it.

## Plan, specify, and deliver

Use `btav-plan` for a quick implementation plan. Use `btav-spec` when you want to agree on product behavior and write a technical design for `btav-deliver` to build.

| Harness | Plan | Specify | Deliver or resume |
|---|---|---|---|
| Claude | `/btav-plan <request>` | `/btav-spec <request>` | `/btav-deliver <spec-directory>` |
| Codex | `$btav-plan <request>` | `$btav-spec <request>` | `$btav-deliver <spec-directory>` |
| Pi | `/skill:btav-plan <request>` | `/skill:btav-spec <request>` | `/skill:btav-deliver <spec-directory>` |

`btav-deliver` loops and builds from ready specs, runs checks, reviews the changes, and drafts PR text. Run it again to resume. You handle commits, publishing, merging, and deployment.

### Store plans and specs in Obsidian

Export the absolute path to your local vault folder in `~/.zshenv.local` and launch your coding tool from a new Zsh session.

```zsh
export OBSIDIAN_VAULT_PATH="$HOME/path/to/My Vault"
```

Plans save as `plan.md` and specs as `product.md` and `tech.md` under `$OBSIDIAN_VAULT_PATH/btav/<project>/<change>/`. An explicit destination takes precedence. With the variable unset, plans stay in chat and specs follow the project's convention, defaulting to `docs/specs/<change>/`.

To deliver a spec saved in Obsidian, start in the target checkout and pass the absolute spec directory to `btav-deliver`. Quote a path containing spaces.

## Review work in progress

On a feature branch, `btav-review` defaults to committed changes against the default branch. To review local edits, ask for the working changes explicitly. For example, in Codex:

```text
$btav-review review my staged, unstaged, and untracked changes
```
