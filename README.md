# cs — claude start

A tiny git-worktree launcher for coding agents. One command creates a worktree, drops
you into it, and starts your agent. Branch naming is **deferred**: start on a throwaway
`wip/*` branch, then let Claude name it from the diff once the work has taken shape.

Built to run inside your current terminal/workspace — it does **not** spawn a new one.

## The flow

```
cs new                 # worktree off origin/master on a temp branch wip/quick-owl, cd in, launch claude
# ...work until the change has a shape...
cs name                # Claude reads the diff, renames wip/quick-owl -> tom.collins/teardown-grant
```

Or name it up front when you already know:

```
cs new teardown-grant  # branch tom.collins/teardown-grant directly (no temp, no rename)
```

You never have to run `cs name` by hand: a Claude Code hook runs it automatically on your
first `git commit` while the branch is still `wip/*` (see Setup). It is a no-op on any
branch that isn't pending, so branches you didn't start with `cs` are never touched.

## Commands

| Command | What it does |
| --- | --- |
| `cs new [slug]` | Create a worktree off `origin/<base_branch>`, `cd` into it, launch `<agent>`. With `slug` → `<branch_prefix><slug>`; without → `<pending_prefix><random>`. |
| `cs name [slug]` | Rename a `<pending_prefix>*` branch to `<branch_prefix><slug>`. With `slug` → used directly (how an in-session agent passes its own context); without → a headless Claude derives one from the staged/working diff. No-op on non-pending branches. |
| `cs list` | List worktrees under `worktree_dir` with branch and clean/dirty state. |
| `cs rm [target] [--force]` | Remove a worktree (current dir, or by slug/branch) and delete its branch. Refuses on uncommitted changes unless `--force`. |
| `cs clean [--yes]` | Remove worktrees whose branch is merged into `origin/<base_branch>` and are clean. Dry-run unless `--yes`; squash-merged branches aren't detected — use `cs rm <branch>`. |
| `cs setup` | Install the shell shim, the PreToolUse hook, and the config file. |

## Requirements

- macOS or Linux with **zsh** (the shell shim provides the `cd`; a plain binary can't change your shell's directory).
- `git`, `jq`, and the `claude` CLI on your `PATH`.

## Setup

```
git clone <this-repo> ~/src/claude-start
~/src/claude-start/bin/cs setup
source ~/.zshrc
```

Then edit `~/.config/claude-start/config.json` and set `branch_prefix` (e.g. `"tom.collins/"`).

`cs setup` is idempotent and performs exactly these steps — do them by hand if you prefer:

1. **Config** — copies `config.example.json` to `~/.config/claude-start/config.json` (if absent).
2. **Binary on PATH** — symlinks `bin/cs` to `~/.local/bin/cs`.
3. **Shell shim** — appends a `cs()` function to `~/.zshrc` between
   `# >>> claude-start (cs) >>>` markers. The function intercepts `cs new`, reads the
   worktree path the binary prints, `cd`s into it, and launches the agent. All other
   subcommands pass straight through to the binary.
4. **PreToolUse hook** — registers `hooks/pretooluse-cs-name.sh` in `~/.claude/settings.json`
   under `hooks.PreToolUse` with matcher `Bash`. The hook runs `cs name` before a
   `git commit`; it fails open, so a commit is never blocked.

## Configuration

`~/.config/claude-start/config.json` (each key is overridable by a `CS_<KEY>` env var):

| Key | Default | Meaning |
| --- | --- | --- |
| `branch_prefix` | `""` | Prefix for named branches, e.g. `tom.collins/`. |
| `pending_prefix` | `wip/` | Prefix marking an unnamed branch awaiting `cs name`. |
| `worktree_dir` | `~/.worktrees` | Where worktrees are created. |
| `base_branch` | `master` | Branch new worktrees are cut from (`origin/<base_branch>`). |
| `agent` | `claude` | Command launched after `cd`ing into a new worktree. |

## How deferred naming stays safe

The "is this branch waiting to be named?" signal is the branch name itself: a branch is
pending **iff** it starts with `pending_prefix` (`wip/`). So `master`, branches you checked
out manually, and already-named branches never match, and both `cs name` and the commit
hook leave them alone. Renaming off the `wip/` prefix clears the pending state — there is
no hidden marker to get out of sync.

## License

MIT
