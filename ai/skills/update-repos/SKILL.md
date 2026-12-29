---
name: update-repos
description: Bring a git repo, or every repo in a folder, up to date. Switches clean merged checkouts to their default branch, fast-forwards them, and removes merged worktrees and stale local branches. Use when asked to update, refresh or clean up local repos. When the current workspace has its own skill for this, use that one instead.
argument-hint: "[directory] [--dry-run]"
user-invocable: true
---

Bring local git checkouts up to date in one pass, without touching work in progress.

The target is the directory the user names, or the current one. When it is a repo, only that repo is updated. Otherwise every repo directly inside it is, hidden folders included. When the target is neither, ask which directory to use.

## Workflow

Each script takes the target directory, and `--dry-run` to print what it would do without changing any checkout, worktree or branch. Do a dry run of all three first when the user wants to see the plan.

1. **Update checkouts**: `bash [skill-root]/scripts/update-checkouts.sh <directory>`. Switches a clean checkout on a merged branch to the default branch, then fast-forwards it. A dirty tree, a detached HEAD, an unmerged branch or a diverged default branch stays where it is.
2. **Remove merged worktrees**: `bash [skill-root]/scripts/prune-worktrees.sh <directory>`. Run it from the session's own working directory, since it keeps the worktree it is run from. It also keeps any that is locked, dirty, has no commits of its own, or holds ignored files that cannot be recreated, such as `.env`.
3. **Delete stale local branches**: `bash [skill-root]/scripts/prune-branches.sh <directory>`. Deletes branches that are merged into the default branch, or whose upstream is gone and whose every commit landed through a squash or rebase. Everything else is kept.
4. **Summarize** in a short table: per repo, the branch it is on and its head, worktrees removed, branches deleted, and anything skipped with the reason the script printed.

## Rules

- Anything that is not clearly stale is reported, never cleaned: a dirty tree, a branch with commits that never landed, a worktree a script kept.
- Never rebase, merge, stash, reset or force a delete to get past a skipped repo. If a step needs one, stop and ask.
- Squash merges are recognized through `gh`. Without it, or in a repo that is not on GitHub, more branches are kept, so say so in the summary.
- These scripts only handle git. Installing dependencies or running a project's own sync step is up to the user.
