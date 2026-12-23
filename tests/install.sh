#!/usr/bin/env bash
# Exercises install.sh and uninstall.sh.
#
# Everything runs against a disposable copy of the repo and a disposable HOME.
# Installed skills are symlinks, so a test that wrote through one would
# otherwise overwrite the real SKILL.md.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

repo="$tmp/repo"
mkdir "$repo"
cp -R "$root/install.sh" "$root/uninstall.sh" "$root/lib.sh" "$root/skills" "$repo/"
unset CODEX_HOME

failures=0
out=""
status=0

begin() {
  echo "- $1"
  export HOME="$tmp/home"
  rm -rf "$HOME"
  mkdir "$HOME"
  claude="$HOME/.claude/skills"
}

# Runs a script from the copied repo, capturing its output and exit status.
script() {
  status=0
  out=$("$repo/$1" "${@:2}" 2>&1) || status=$?
}

check() {
  local what="$1"
  shift
  if ! "$@"; then
    echo "  FAIL: $what"
    failures=$((failures + 1))
  fi
}

exits() { [ "$status" -eq "$1" ]; }
says() { case "$out" in *"$1"*) return 0 ;; *) return 1 ;; esac; }
silent_on() { ! says "$1"; }
missing() { [ ! -e "$1" ] && [ ! -L "$1" ]; }
links_to() { [ -L "$1" ] && [ "$(readlink "$1")" = "$2" ]; }

all_linked() {
  local src
  for src in "$repo"/skills/*/; do
    src="${src%/}"
    links_to "$1/$(basename "$src")" "$src" || return 1
  done
}

real_skill() {
  mkdir -p "$1"
  echo "mine" > "$1/SKILL.md"
}

begin "install links every skill for every target"
script install.sh
check "exits 0" exits 0
for dir in "$claude" "$HOME/.codex/skills" "$HOME/.pi/agent/skills" "$HOME/.gemini/config/skills"; do
  check "all linked in $dir" all_linked "$dir"
done

begin "--target installs for one tool only"
script install.sh --target claude
check "claude linked" all_linked "$claude"
check "codex untouched" missing "$HOME/.codex"

begin "a second install changes nothing"
script install.sh --target claude
script install.sh --target claude
check "exits 0" exits 0
check "still linked" all_linked "$claude"
check "reports existing links" says "ok     btav-how (already linked)"
check "links nothing new" silent_on "link   btav-how"

begin "install prunes stale links and keeps everything else"
mkdir -p "$claude" "$tmp/elsewhere"
ln -s "$tmp/old-checkout/skills/btav-gone" "$claude/btav-gone"
ln -s "$repo/skills/btav-deleted" "$claude/btav-deleted"
ln -s "$repo/skills/btav-how" "$claude/btav-renamed"
ln -s "$tmp/elsewhere" "$claude/btav-other"
ln -s "$tmp/not-there" "$claude/unrelated"
real_skill "$claude/btav-local"
script install.sh --target claude --no-prune
check "--no-prune keeps stale links" test -L "$claude/btav-gone"
script install.sh --target claude
check "removes a broken link into another checkout" missing "$claude/btav-gone"
check "removes a broken link into this checkout" missing "$claude/btav-deleted"
check "removes a link whose skill was renamed" missing "$claude/btav-renamed"
check "keeps a working link elsewhere" links_to "$claude/btav-other" "$tmp/elsewhere"
check "keeps a broken link that isn't btav-*" test -L "$claude/unrelated"
check "keeps a real directory" test -f "$claude/btav-local/SKILL.md"

begin "install keeps a real directory unless --force is given"
real_skill "$claude/btav-how"
script install.sh --target claude
check "skips it" says "skip   btav-how"
check "leaves its content" grep -q "^mine$" "$claude/btav-how/SKILL.md"
script install.sh --target claude --force
check "links the skill" all_linked "$claude"
check "backs up the content" grep -q "^mine$" "$HOME"/.claude/skills-backup/btav-how.*/SKILL.md
check "leaves no backup in the skills dir" test -z "$(find "$claude" -name 'btav-how?*')"

begin "--dry-run changes nothing"
script install.sh --dry-run
check "exits 0" exits 0
check "creates nothing" test -z "$(ls -A "$HOME")"
check "doesn't claim an install" silent_on "Installed"
script install.sh --target claude
script uninstall.sh --target claude --dry-run
check "removes nothing" all_linked "$claude"
check "doesn't claim a removal" silent_on "Removed"

begin "uninstall removes only this repo's links"
mkdir -p "$claude" "$tmp/elsewhere"
ln -s "$tmp/elsewhere" "$claude/btav-other"
real_skill "$claude/btav-local"
script install.sh
script uninstall.sh
check "exits 0" exits 0
check "keeps the working link and real directory" \
  test "$(ls "$claude")" = "$(printf 'btav-local\nbtav-other')"
check "clears other targets" test -z "$(ls -A "$HOME/.codex/skills")"

begin "bad arguments are rejected"
script uninstall.sh --force
check "uninstall rejects --force" exits 2
script uninstall.sh --no-prune
check "uninstall rejects --no-prune" exits 2
script install.sh --nope
check "install rejects an unknown flag" exits 2
script install.sh --target vim
check "install rejects an unknown target" exits 2

echo "- skill files are untouched"
check "copied skills match the originals" diff -r "$root/skills" "$repo/skills"

if [ "$failures" -gt 0 ]; then
  echo "$failures checks failed"
  exit 1
fi
echo "All installer checks passed."
