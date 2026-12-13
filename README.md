# Agent configuration

My user-level rules and settings for Claude Code. This repository is public, so
it holds no employer, client or repository facts. A repository's own facts
belong in that repository's `AGENTS.md`.

| File | What it does |
| --- | --- |
| `AGENTS.md` | The rules: work in slices, make the smallest complete change, protect data. |
| `CLAUDE.md` | Imports `AGENTS.md`, so Claude Code and other agents read one set of rules. |
| `claude/hooks/diff-budget.sh` | Blocks edits once a slice outgrows its review budget. |
| `claude/settings.json` | Template: Auto mode, Git commands that ask first, files Claude must not read, the hook. |
| `install.sh` | Links `CLAUDE.md` and the hook into `~/.claude`. |
| `templates/prompts.md` | Prompts to copy for a slice, a spike and a review. |
| `templates/data-guard/` | Settings and rules to copy into any repository on a machine that holds real data. |

The "Smallest complete change" section adapts
[Ponytail](https://github.com/dietrichgebert/ponytail). Its MIT licence is in
`licenses/ponytail.txt`.

## How I work with agents

| Level | What it is | Size |
| --- | --- | --- |
| Epic | A goal that takes weeks | Several features |
| Feature | A behaviour a user can see | Several tasks |
| Task | One pull request of one or two slices | Under about 400 added lines |
| Slice | One commit that delivers one behaviour I can check | About 200 added lines |

I usually squash a task's commits into one when I merge.

A session runs one slice:

1. I write a brief that fits on one screen: the goal, the one output I will
   show, and what is out of scope. If it needs more, it is two tasks. I start
   from the slice prompt in `templates/prompts.md`.
2. The agent states the slice in three lines. I say go.
3. The agent builds the slice, then stops.
4. I review the diff in VS Code's Source Control panel and commit it. If I
   would write "not reviewed" in the message, I review it or throw it away.
5. I start a new session, or run `/clear`, for the next slice. A one-line
   pointer to the last commit is enough context.

Before I merge a pull request, I run the review prompt in a fresh session.

Two more good habits to have:

- Keep generated output out of git. Ignore `results/`, and commit only a short
  note on what the results mean.
- Time-box exploration as a spike in one script. Keep it apart from work I
  show others.

## Install

1. Install `git` and `jq` (`brew install jq`). Without `jq` the hook lets every
   edit through, so `install.sh` stops until it is there.
2. Clone to `~/agent-config`, because `CLAUDE.md` imports the rules from there.
   Set a personal email, so no work address lands in this public history.

   ```bash
   git clone https://github.com/AndreiRoibu/agent-config.git ~/agent-config
   cd ~/agent-config
   git config user.email "<your personal email>"
   ./install.sh
   ```

   `install.sh` moves a file it replaces to `<name>.bak`, and stops if that
   backup already exists. It is safe to rerun.
3. Apply the settings template. Claude Code writes to its settings file, so a
   link would send those writes here. This command keeps the machine's extra
   folders, takes the rest from the template and saves the old file as
   `settings.json.bak`.

   ```bash
   live=~/.claude/settings.json
   [ -f "$live" ] || echo '{}' >"$live"
   cp "$live" "$live.bak"
   tmp="$(mktemp)"
   jq --slurpfile live "$live" \
     '.permissions.additionalDirectories = ($live[0].permissions.additionalDirectories // [])' \
     claude/settings.json >"$tmp" && chmod 644 "$tmp" && mv "$tmp" "$live"
   ```

4. In Claude Code, run `/memory`, `/hooks` and `/permissions` to check.

To update another machine, run `git pull && ./install.sh` here. Apply the
template again if `claude/settings.json` changed.

To undo, remove the link, then move the backup back. Never copy onto a link,
because `cp` writes through it into this repository.

## Guard real data in a repository

Guard every repository on a machine that holds real data, even when the
repository itself holds none. An agent looking for "the real samples" can find
them anywhere on the disk it can reach.

The rules in `AGENTS.md` ask the agent to leave real data alone. Settings in the
repository make Claude Code enforce it. Set them up before the data arrives.

1. Keep the real data outside the repository, so it cannot be committed.
2. Copy `templates/data-guard/settings.json` to the repository's
   `.claude/settings.json`. Replace `~/path/to/real-data` in all three places.
3. Add the hosts your code must reach to `allowedDomains`. Shell commands run
   in a sandbox that reaches no other host and cannot read the data.
4. Paste `templates/data-guard/AGENTS.md` into the repository's `AGENTS.md`,
   and fill in the placeholders.
5. In Claude Code, run `/permissions` and `/sandbox` to check the rules loaded.

## Diff budget

Before Claude edits a file, `diff-budget.sh` counts the added lines not yet
committed in that file's repository. It counts staged and unstaged changes and
new files git does not ignore. It skips deleted lines, lock files and binary
files. Over 400 lines, the edit is blocked. Claude must stop and ask you to
review and commit, or to split the work.

Commits and pushes ask first, because a commit resets the count. To allow more
in one repository, for example for a large rename, run this there:

```bash
git config agentconfig.diffbudget 1500
```

The setting lives in `.git/config`, so the team never sees it. Remove it with
`git config --unset agentconfig.diffbudget` when the large change is done.
Claude must ask before it runs either command.

After you change the hook, run `./tests/test_diff_budget.sh`.
