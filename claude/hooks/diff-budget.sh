#!/usr/bin/env bash
# PreToolUse hook (Edit|Write|NotebookEdit). Blocks the edit once the edited
# file's repository holds more uncommitted added lines than its budget, so a
# slice must be reviewed and committed before the agent goes on.
#
# Counts added lines in tracked files (staged or not) and every line of
# untracked files git does not ignore. Skips lock files and binary files.
# Budget: 400, or `git config agentconfig.diffbudget <n>` in that repository.
# Not in a repository, or no jq: allow.
set -uo pipefail

file="$(jq -r '.tool_input.file_path // .tool_input.notebook_path // empty' 2>/dev/null)"
[ -n "$file" ] || exit 0
dir="$(dirname "$file")"
while [ ! -d "$dir" ] && [ "$dir" != "/" ]; do dir="$(dirname "$dir")"; done
repo="$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null)" || exit 0
cd "$repo" || exit 0

budget="$(git config --get agentconfig.diffbudget || echo 400)"
base=HEAD
git rev-parse -q --verify HEAD >/dev/null || base="$(git hash-object -t tree /dev/null)"
lock='(^|/)([^/]*\.lock|package-lock\.json|pnpm-lock\.yaml)$'

tracked="$(git diff --numstat "$base" | awk -v lock="$lock" '$1 != "-" && $3 !~ lock { n += $1 } END { print n + 0 }')"
untracked=0
while IFS= read -r path; do
  [[ "$path" =~ $lock ]] && continue
  # grep prints 0 and exits 1 for an empty or binary file, so read only its count.
  count="$(grep -Ic '' "$path" 2>/dev/null)"
  untracked=$((untracked + ${count:-0}))
done < <(git ls-files --others --exclude-standard)

added=$((tracked + untracked))
[ "$added" -le "$budget" ] && exit 0

cat >&2 <<EOF
Diff budget reached: $added uncommitted added lines in $repo (limit $budget).
Stop editing. Tell the user to review and commit this slice, or propose a split.
Never raise the limit yourself. Only the user may, with:
git config agentconfig.diffbudget <lines>
EOF
exit 2
