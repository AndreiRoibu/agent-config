#!/usr/bin/env bash
# Tests claude/hooks/diff-budget.sh against scratch repositories.
# Run it from anywhere with ./tests/test_diff_budget.sh.
set -uo pipefail

hook="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)/claude/hooks/diff-budget.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
failures=0

# Prints the hook's exit status for an edit to the file $1.
status_for() {
  jq -n --arg p "$1" '{tool_input: {file_path: $p}}' | bash "$hook" 2>/dev/null
  echo $?
}

expect() {
  local want="$1" name="$2" file="$3" got
  got="$(status_for "$file")"
  if [ "$got" = "$want" ]; then echo "ok   $name"; else echo "FAIL $name (exit $got)"; failures=$((failures + 1)); fi
}

lines() { seq "$1" >"$2"; }

repo="$work/repo"
mkdir -p "$repo" && git -C "$repo" init -q
git -C "$repo" -c user.name=t -c user.email=t@t commit -q --allow-empty -m start

lines 300 "$repo/a.py"
expect 0 "allows 300 untracked lines" "$repo/a.py"
lines 200 "$repo/b.py"
expect 2 "blocks 500 untracked lines" "$repo/a.py"

git -C "$repo" add a.py b.py
expect 2 "counts staged lines too" "$repo/a.py"
git -C "$repo" -c user.name=t -c user.email=t@t commit -q -m slice
expect 0 "allows again after a commit" "$repo/a.py"

lines 500 "$repo/uv.lock"
expect 0 "skips lock files" "$repo/a.py"
echo "results/" >"$repo/.gitignore" && mkdir -p "$repo/results" && lines 900 "$repo/results/out.csv"
expect 0 "skips ignored files" "$repo/a.py"

: >"$repo/a.py"
expect 0 "does not count deleted lines" "$repo/a.py"

lines 450 "$repo/c.py"
git -C "$repo" config agentconfig.diffbudget 1000
expect 0 "follows a raised budget" "$repo/c.py"
git -C "$repo" config --unset agentconfig.diffbudget
expect 2 "blocks again at the default" "$repo/new/dir/d.py"

fresh="$work/fresh"
mkdir -p "$fresh" && git -C "$fresh" init -q && lines 450 "$fresh/x.py"
expect 2 "works before the first commit" "$fresh/x.py"

odd="$work/odd"
mkdir -p "$odd" && git -C "$odd" init -q
: >"$odd/a-empty" && lines 500 "$odd/z-large.py"
expect 2 "counts past an empty untracked file" "$odd/z-large.py"
rm "$odd/a-empty" && printf 'x\0y' >"$odd/a-image.bin"
expect 2 "counts past a binary untracked file" "$odd/z-large.py"

mkdir -p "$work/loose" && lines 900 "$work/loose/x.py"
expect 0 "allows files outside a repository" "$work/loose/x.py"

[ "$failures" -eq 0 ] && echo "all passed" || { echo "$failures failed"; exit 1; }
