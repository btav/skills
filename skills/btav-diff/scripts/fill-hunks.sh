#!/usr/bin/env bash
# Copies diff hunks into a walkthrough, so the agent doesn't retype them.
#
# usage: fill-hunks.sh <diff-file> <notes.md> > walkthrough.md
#
# Under each "### `path` — `@@ -1,2 +1,3 @@`" heading in the notes, prints the
# matching hunk from the diff. Fails if a heading matches no hunk. Lists hunks
# that have no heading on stderr.
set -euo pipefail

if [ $# -ne 2 ]; then
  echo "usage: fill-hunks.sh <diff-file> <notes.md> > walkthrough.md" >&2
  exit 2
fi
for file in "$@"; do
  [ -r "$file" ] || { echo "fill-hunks.sh: cannot read $file" >&2; exit 2; }
done

awk '
function clean(path) {
  sub(/\t$/, "", path)
  gsub(/^"|"$/, "", path)
  sub(/^[abciow]\//, "", path)
  return path
}
function size(range, parts) { return split(range, parts, ",") == 2 ? parts[2] + 0 : 1 }

# Counts lines from the @@ header, because a removed line can look like "--- x".
part == "diff" && (old > 0 || new > 0) {
  mark = substr($0, 1, 1)
  if (mark != "\\" && mark != "+") old--
  if (mark != "\\" && mark != "-") new--
  text[NR] = $0
  last[key] = NR
  next
}
part == "diff" && /^\\/ && key != "" { text[NR] = $0; last[key] = NR; next }
part == "diff" && /^diff / { key = ""; next }
part == "diff" && /^--- / { path = clean(substr($0, 5)); next }
part == "diff" && /^\+\+\+ / { if ($0 !~ /^\+\+\+ \/dev\/null/) path = clean(substr($0, 5)); next }
part == "diff" && /^@@ -[0-9,]+ \+[0-9,]+ @@/ {
  split($0, field, " ")
  old = size(substr(field[2], 2))
  new = size(substr(field[3], 2))
  header = "@@ " field[2] " " field[3] " @@"
  key = path SUBSEP header
  text[NR] = $0
  first[key] = last[key] = NR
  if (!(path in total)) paths[++path_count] = path
  headers[path, ++total[path]] = header
  next
}
part == "diff" { next }

{ print }
/^### `[^`]+`.*`@@ [^`]+ @@`/ {
  split($0, field, "`")
  key = field[2] SUBSEP field[4]
  if (!(key in first)) {
    printf "line %d: no hunk %s in %s\n", FNR, field[4], field[2] > "/dev/stderr"
    for (i = 1; i <= total[field[2]]; i++) print "  it has " headers[field[2], i] > "/dev/stderr"
    failed = 1
    next
  }
  shown[key] = 1
  # The fence must be longer than any run of backticks inside the hunk.
  fence = "```"
  for (i = first[key]; i <= last[key]; i++) {
    rest = text[i]
    while (match(rest, /`+/)) {
      while (length(fence) <= RLENGTH) fence = fence "`"
      rest = substr(rest, RSTART + RLENGTH)
    }
  }
  print "\n" fence "diff"
  for (i = first[key]; i <= last[key]; i++) print text[i]
  print fence
}

END {
  for (p = 1; p <= path_count; p++) {
    path = paths[p]
    missing = 0
    list = ""
    for (i = 1; i <= total[path]; i++) {
      if ((path SUBSEP headers[path, i]) in shown) continue
      missing++
      list = list " " headers[path, i]
    }
    if (!missing) continue
    if (missing == total[path]) list = " all " missing
    print "no entry: " path ":" list > "/dev/stderr"
  }
  exit failed
}
' part=diff "$1" part=notes "$2"
