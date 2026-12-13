# Agent configuration

My user-level rules and settings for Claude Code. They hold no company
or repository facts, so they work in any repository and at any job. Repository
facts belong in that repository's own `AGENTS.md`.

Last checked in December 2026 with Claude Code on macOS.

## Quick start on a new machine

1. Install `git`, `bash` and `jq` (`sudo apt install jq` or `brew install jq`).
   The diff-budget hook needs `jq`. Without it the hook lets every edit
   through, so `install.sh` refuses to run until it is there.
2. Give the account you will clone with access to this private repository. At
   a new job, follow [Start a new job](#start-a-new-job) first.
3. Clone and install. The clone must be at `~/agent-config`, because
   `CLAUDE.md` imports `~/agent-config/AGENTS.md`.

   ```bash
   git clone git@github.com:AndreiRoibu/agent-config.git ~/agent-config
   cd ~/agent-config
   git config user.email "<your personal email>"
   ./install.sh
   ```

   Use `https://github.com/AndreiRoibu/agent-config.git` instead if the
   account has no SSH key. `install.sh` moves any file it replaces to
   `<name>.bak` and is safe to rerun.
4. Apply the settings templates. See
   [Apply the settings templates](#apply-the-settings-templates).
5. Check the result. In Claude Code, run `/memory`, `/hooks` and
   `/permissions`.

## How to

### Start a new job

1. Check the new employer's rules on keeping personal repositories on a work
   machine.
2. Signed in to GitHub as `AndreiRoibu`, open this repository's
   **Settings**, then **Collaborators**, and invite the new work account.
3. Signed in as the work account, accept the invite at
   https://github.com/AndreiRoibu/agent-config/invitations.
4. Follow the quick start. Keep company facts out of this repository, because
   it leaves with you.

### Leave a job

1. Commit and push any last edits from the work machine.
2. Signed in as `AndreiRoibu`, remove the work account under the repository's
   **Settings**, then **Collaborators**. Until you do, it can still push here.

### Change a rule

1. Edit the file here. Linked files take effect in the next session.
2. Run `./install.sh` again if you added a hook.
3. Run `./tests/test_diff_budget.sh` if you changed the diff-budget hook. It
   uses throwaway folders and never touches the real ones.
4. Commit and push.

### Update another machine

```bash
cd ~/agent-config && git pull && ./install.sh
```

If `claude/settings.json` changed, apply the template again, because
`install.sh` never writes settings files.

### Apply the settings templates

Claude Code writes to its settings file itself, so that stays a plain file on
each machine and the copy here is a template.

Run this from `~/agent-config`. It keeps the machine's extra
folders and takes everything else from the template. It saves the old file as
`settings.json.bak`, and also works when the machine has no settings file yet.
It replaces the machine's list of always-allowed commands, so expect a few
permission prompts at first.

```bash
live=~/.claude/settings.json
[ -f "$live" ] || echo '{}' >"$live"
cp "$live" "$live.bak"
tmp="$(mktemp)"
jq --slurpfile live "$live" \
  '.permissions.additionalDirectories = ($live[0].permissions.additionalDirectories // [])' \
  claude/settings.json >"$tmp" && chmod 644 "$tmp" && mv "$tmp" "$live"
```

### Fix a setting a tool rejects

The template is a snapshot, and settings change between Claude Code versions.
If Claude Code refuses to start or ignores a setting, check its current
settings documentation, fix the template here, apply it again, and commit.

### Undo

`install.sh` keeps a file it replaced as `<name>.bak` next to it. To put it
back, remove the link first. Never copy onto a link, because `cp` writes
through it and overwrites the file in this repository.

```bash
rm ~/.claude/CLAUDE.md           # removes only the link
mv ~/.claude/CLAUDE.md.bak ~/.claude/CLAUDE.md
```

To remove the setup completely, delete every link and copy listed in
[What goes where](#what-goes-where) the same way, then copy back what you need.

## Reference

### What goes where

| File here | Live location | How |
| --- | --- | --- |
| `CLAUDE.md` | `~/.claude/CLAUDE.md` | link, imports `AGENTS.md` from here |
| `claude/hooks/*.sh` | `~/.claude/hooks/` | one link per file |
| `claude/settings.json` | `~/.claude/settings.json` | template |

### Diff budget

`diff-budget.sh` keeps each slice small enough to review. Before Claude edits a
file, it counts the added lines not yet committed in that file's repository. It
counts staged and unstaged changes and new files git does not ignore. It skips
deleted lines, lock files and binary files. Over 400 lines, the edit is blocked
and Claude must stop and ask you to review and commit, or to split the work.

To allow more in one repository, for example for a large rename, run this in
that repository:

```bash
git config agentconfig.diffbudget 1500
```

The setting lives in `.git/config`, so the team never sees it. Remove it with
`git config --unset agentconfig.diffbudget` when the large change is done.
Claude must ask before it runs either command.

## Why it is shaped this way

- **`settings.json` is a template, not a link.** Claude Code writes to it, for
  example when you approve a command. As a link, those writes would land here,
  and saving by replacing the file would break the link.
- **`CLAUDE.md` only imports `AGENTS.md`.** Codex, Copilot and Cursor read
  `AGENTS.md`, so one file serves every tool.
- **The instruction files hold rules only.** They are loaded into every
  session, so the reasoning lives here instead.
- **Commits, pushes and Git commands that are hard to undo ask first.**
  `claude/settings.json` lists them under `ask`. A commit resets the diff
  budget, so the agent must not commit without you. The rules in `AGENTS.md`
  are requests the model usually follows. This list is enforced by Claude Code
  itself.
