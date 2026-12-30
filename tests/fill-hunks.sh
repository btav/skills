#!/usr/bin/env bash
# Exercises skills/btav-diff/scripts/fill-hunks.sh on a disposable Git repo.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
fill="$root/skills/btav-diff/scripts/fill-hunks.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1

failures=0

check() {
  local what="$1"
  shift
  if ! "$@"; then
    echo "  FAIL: $what"
    failures=$((failures + 1))
  fi
}

run() {
  status=0
  "$fill" "$tmp/diff" "$tmp/notes.md" >"$tmp/out.md" 2>"$tmp/err" || status=$?
}

exits() { [ "$status" -eq "$1" ]; }
has() { grep -qxF -- "$2" "$1"; }
empty() { [ ! -s "$1" ]; }

# entry <path> <header>: prints a walkthrough entry with no diff block.
entry() {
  # shellcheck disable=SC2016
  printf '### `%s` — `%s`\n\n#### Change\nChanges it.\n' "$1" "$2"
}

mkdir "$tmp/repo"
cd "$tmp/repo"
git init -q
git config user.name test
git config user.email test@example.com
seq 1 40 >two-hunks.txt
printf -- '-- old comment\nkeep\n' >query.sql
printf 'gone\n' >deleted.txt
printf 'no newline' >"with space.txt"
printf 'text\n' >doc.md
git add .
git commit -qm base
sed -e 's/^3$/three/' -e 's/^30$/thirty/' two-hunks.txt >next && mv next two-hunks.txt
printf -- '++ new comment\nkeep\n' >query.sql
rm deleted.txt
printf 'changed, no newline' >"with space.txt"
# shellcheck disable=SC2016
printf 'text\n\n````\ncode\n````\n' >doc.md
printf 'added\n' >new.txt
git add .
git diff --cached >"$tmp/diff"

echo "- every hunk is copied exactly"
: >"$tmp/notes.md"
path=""
while IFS= read -r line; do
  case "$line" in
    "diff --git "*) path="${line##* b/}" ;;
    "@@ "*) entry "$path" "$(sed -E 's/^(@@ [^@]+ @@).*/\1/' <<<"$line")" >>"$tmp/notes.md" ;;
  esac
done <"$tmp/diff"
run
check "exits 0" exits 0
check "reports nothing missing" empty "$tmp/err"
grep -vE '^(diff --git|index|new file|deleted file|--- (a/|/dev)|\+\+\+ (b/|/dev))' "$tmp/diff" >"$tmp/want"
awk '/^`+diff$/ { fence = substr($0, 1, length($0) - 4); next } $0 == fence { fence = ""; next } fence != "" { print }' \
  "$tmp/out.md" >"$tmp/got"
check "hunks match the diff" diff "$tmp/want" "$tmp/got"
check "found all seven hunks" [ "$(grep -c '^@@ ' "$tmp/got")" -eq 7 ]
check "removed line that looks like a file header is kept" has "$tmp/got" "--- old comment"
check "fence is longer than backticks in the hunk" has "$tmp/out.md" '`````diff'
check "notes are kept" [ "$(grep -c '^#### Change$' "$tmp/out.md")" -eq 7 ]

echo "- hunks without an entry are listed"
{
  entry two-hunks.txt "@@ -1,6 +1,6 @@"
  printf -- '---\n\n### Mechanical: other files\n\n#### Change\nOne cause.\n'
} >"$tmp/notes.md"
run
check "exits 0" exits 0
check "lists the skipped hunk of a file that has an entry" has "$tmp/err" "no entry: two-hunks.txt: @@ -27,7 +27,7 @@"
check "counts the hunks of a file with no entries" has "$tmp/err" "no entry: doc.md: all 1"
check "keeps mechanical entries" has "$tmp/out.md" "### Mechanical: other files"

echo "- a heading that matches no hunk fails"
entry two-hunks.txt "@@ -9,9 +9,9 @@" >"$tmp/notes.md"
run
check "exits 1" exits 1
check "names the heading" has "$tmp/err" "line 1: no hunk @@ -9,9 +9,9 @@ in two-hunks.txt"
check "lists the hunks the file has" has "$tmp/err" "  it has @@ -1,6 +1,6 @@"

echo "- a missing file fails"
status=0
"$fill" "$tmp/diff" "$tmp/none.md" >/dev/null 2>&1 || status=$?
check "exits 2" exits 2

if [ "$failures" -gt 0 ]; then
  echo "$failures checks failed"
  exit 1
fi
echo "All fill-hunks checks passed."
