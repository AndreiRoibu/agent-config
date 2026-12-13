#!/usr/bin/env bash
# Links CLAUDE.md and the hooks into ~/.claude. Safe to rerun. A file in the
# way is moved to <name>.bak. settings.json is a template you apply by hand
# (see README.md), because Claude Code writes to it.
set -euo pipefail

# Without jq the diff-budget hook fails open and lets every edit through.
command -v jq >/dev/null || { echo "error: install jq first" >&2; exit 1; }

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
if [ "$repo" != "$(cd "$HOME" && pwd -P)/agent-config" ]; then
  echo "error: clone to ~/agent-config, because CLAUDE.md imports it from there" >&2
  exit 1
fi

link() {
  if [ -e "$2" ] && [ ! -L "$2" ]; then
    [ ! -e "$2.bak" ] || { echo "error: $2.bak exists, so move it away first" >&2; exit 1; }
    mv "$2" "$2.bak" && echo "moved $2 to $2.bak"
  fi
  ln -sfn "$repo/$1" "$2"
}

mkdir -p "$HOME/.claude/hooks"
link CLAUDE.md "$HOME/.claude/CLAUDE.md"
for hook in "$repo"/claude/hooks/*.sh; do
  link "claude/hooks/${hook##*/}" "$HOME/.claude/hooks/${hook##*/}"
done
