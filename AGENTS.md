# Working on this repo

This repo holds btav's AI coding skills and the scripts that install them for Claude, Codex, Pi, and Antigravity.

`install.sh` links each folder in `skills/` into every tool's skills folder. An edit in the installed checkout changes the live skills at once, and so does switching branches there. Use a separate Git worktree for work in progress.

## Add or rename a skill

1. Create `skills/<name>/SKILL.md`. In its frontmatter, set `name` to the folder name, write a `description`, and set `disable-model-invocation: true`. Add `argument-hint` if the skill takes input.
2. Create `skills/<name>/agents/openai.yaml` with `allow_implicit_invocation: false` under `policy:` and a `default_prompt` under `interface:` that mentions `$<name>`. Codex ignores `disable-model-invocation`, so this file is what stops it from starting the skill on its own.
3. Add the skill to the list in `README.md`.
4. Add a row to the routing table in `skills/btav-mode/SKILL.md`.
5. After the change merges, update the installed checkout and run `./install.sh` there. It links new skills and removes links to old names.

Link to shared files with relative paths, such as `../btav-review/references/diff-selection.md`. Skills are installed side by side, so these links work in every tool.

## Check your changes

```bash
scripts/check-skills.sh
tests/install.sh
tests/fill-hunks.sh
shellcheck -x install.sh uninstall.sh lib.sh scripts/*.sh tests/*.sh skills/*/scripts/*.sh
```

CI runs the same commands on every pull request.

Never test installer changes against your real home folder. Writing to an installed skill writes through the link to the source file. `tests/install.sh` uses a temporary copy of the repo and a temporary `HOME`; add new cases there.

Scripts must run on the bash 3.2 that ships with macOS. CI runs on Linux with a newer bash, so run the checks on a Mac too.
