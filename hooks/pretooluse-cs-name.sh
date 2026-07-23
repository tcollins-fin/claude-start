#!/usr/bin/env bash
# Claude Code PreToolUse hook: when a `git commit` runs on a pending (wip/*) branch,
# have `cs name` rename it first. Fail-open — always exit 0 so a commit is never blocked.
set -uo pipefail

payload="$(cat)"
command -v jq >/dev/null 2>&1 || exit 0

tool="$(printf '%s' "$payload" | jq -r '.tool_name // empty' 2>/dev/null)"
[[ "$tool" == "Bash" ]] || exit 0

cmd="$(printf '%s' "$payload" | jq -r '.tool_input.command // empty' 2>/dev/null)"
printf '%s' "$cmd" | grep -Eq 'git[[:space:]]+commit' || exit 0

cwd="$(printf '%s' "$payload" | jq -r '.cwd // empty' 2>/dev/null)"
[[ -n "$cwd" && -d "$cwd" ]] || exit 0

cs_bin="$(command -v cs || echo "$HOME/.local/bin/cs")"
[[ -x "$cs_bin" ]] || exit 0

# cs name is a no-op unless the branch is pending, so this is cheap off the hot path.
( cd "$cwd" && "$cs_bin" name >/dev/null 2>&1 ) || true
exit 0
