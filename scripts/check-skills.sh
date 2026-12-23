#!/usr/bin/env bash
# Checks that every skill is complete, explicit-invocation only, and listed.
set -euo pipefail

cd "$(dirname "$0")/.."

mode_file=skills/btav-mode/SKILL.md
failures=0

fail() {
  echo "$1: $2"
  failures=$((failures + 1))
}

# frontmatter <file>: prints the lines between the opening and closing ---.
frontmatter() {
  awk 'NR == 1 { if ($0 != "---") exit; next } $0 == "---" { exit } { print }' "$1"
}

for dir in skills/*/; do
  dir="${dir%/}"
  name=$(basename "$dir")
  skill="$dir/SKILL.md"
  codex="$dir/agents/openai.yaml"

  if [ -f "$skill" ]; then
    meta=$(frontmatter "$skill")
    grep -qxF "name: $name" <<<"$meta" || fail "$skill" "name must be '$name', matching its folder"
    grep -qE '^description: .+' <<<"$meta" || fail "$skill" "description is missing"
    grep -qxF 'disable-model-invocation: true' <<<"$meta" ||
      fail "$skill" "must set 'disable-model-invocation: true'"
  else
    fail "$skill" "file is missing"
  fi

  # Codex ignores disable-model-invocation and reads its own policy file.
  if [ -f "$codex" ]; then
    grep -qxF '  allow_implicit_invocation: false' "$codex" ||
      fail "$codex" "must set 'allow_implicit_invocation: false'"
    grep -qE "^  default_prompt: .*\\\$${name}[^a-z-]" "$codex" ||
      fail "$codex" "default_prompt must mention \$$name"
  else
    fail "$codex" "file is missing"
  fi

  grep -qF -- "- \`$name\` " README.md || fail README.md "$name is not in the skills list"
  if [ "$name" != btav-mode ]; then
    grep -qF "| \`$name\` |" "$mode_file" || fail "$mode_file" "$name is not in the routing table"
  fi
done

# Every skill named in the docs must exist.
while IFS=: read -r file name; do
  [ -d "skills/$name" ] || fail "$file" "names $name, which is not in skills/"
done < <(grep -roE --include='*.md' 'btav-[a-z]+(-[a-z]+)*' README.md skills | sort -u)

# Every relative Markdown link must resolve.
while IFS=: read -r file link; do
  link="${link#](}"
  link="${link%)}"
  link="${link%%#*}"
  case "$link" in ''|*://*|mailto:*) continue ;; esac
  [ -e "$(dirname "$file")/$link" ] || fail "$file" "broken link to $link"
done < <(grep -roE --include='*.md' '\]\([^) ]+\)' README.md skills | sort -u)

if [ "$failures" -gt 0 ]; then
  echo "$failures problems found"
  exit 1
fi
echo "All skill checks passed."
