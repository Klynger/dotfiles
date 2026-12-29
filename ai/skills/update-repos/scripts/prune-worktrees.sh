#!/bin/bash
# Remove linked worktrees whose branch is merged into the default branch.
#
# Works on the given directory when it is a repo, otherwise on every repo
# directly inside it. Only the worktree goes, prune-branches.sh then deletes
# its branch. A worktree is kept when it is locked, detached, dirty, in use by
# this session, holds ignored files that cannot be recreated, or when its
# branch has no commits of its own yet.
#
# Usage: prune-worktrees.sh [--dry-run] [directory]
set -u

. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
session_dir=$(pwd -P)
parse_args "$@"

# Ignored paths that tools recreate. Any other ignored file, such as .env,
# would be lost with the worktree.
disposable='(^|/)(node_modules|dist|\.next|\.turbo|\.cache|\.venv|__pycache__|\.DS_Store)(/|$)'

prune_worktree() {
  local repo="$1" path="$2" branch="$3" locked="$4" name
  name="$(basename "$repo"): worktree $path"

  if [ ! -d "$path" ]; then
    echo "$name kept, its directory is gone (git worktree prune clears the record)"
  elif [ "$locked" = 1 ]; then
    echo "$name kept, locked"
  elif [ -z "$branch" ]; then
    echo "$name kept, detached HEAD"
  elif [ "$branch" = "$default" ]; then
    echo "$name kept, on $default"
  elif case "$session_dir/" in "$path"/*) true ;; *) false ;; esac; then
    echo "$name kept, this session runs in it"
  elif [ -n "$(git -C "$path" status --porcelain)" ]; then
    echo "$name kept, uncommitted changes"
  elif is_ancestor_of_default "$repo" "$branch"; then
    # A tip on the default branch's own line is a branch nobody committed to
    # yet, or a fast-forward merge. The two look the same, so keep it.
    if git -C "$repo" rev-list --first-parent "refs/remotes/origin/$default" | grep -qx "$(git -C "$repo" rev-parse "refs/heads/$branch")"; then
      echo "$name kept, $branch has no commits of its own"
      return
    fi
    remove_worktree "$repo" "$path" "$branch" "$name"
  elif is_squash_merged "$repo" "$branch"; then
    remove_worktree "$repo" "$path" "$branch" "$name"
  else
    echo "$name kept, $branch is not merged"
  fi
}

remove_worktree() {
  local repo="$1" path="$2" branch="$3" name="$4" ignored
  ignored=$(git -C "$path" ls-files --others --ignored --exclude-standard --directory | grep -vE "$disposable" | head -3 | tr '\n' ' ')
  if [ -n "$ignored" ]; then
    echo "$name kept, ignored files would be lost: $ignored"
  elif [ "$dry_run" = 1 ]; then
    echo "$name would be removed, $branch is merged"
  elif git -C "$repo" worktree remove "$path" 2>/dev/null; then
    echo "$name removed, $branch is merged"
  else
    echo "$name kept, git refused to remove it"
  fi
}

list_repos "$root" | while read -r repo; do
  prepare_repo "$repo" || continue
  # The first record is the main checkout. A blank line ends each record.
  git -C "$repo" worktree list --porcelain | {
    first=1 path="" branch="" locked=0
    while IFS= read -r line; do
      case "$line" in
        "worktree "*) path="${line#worktree }" ;;
        "branch refs/heads/"*) branch="${line#branch refs/heads/}" ;;
        locked*) locked=1 ;;
        "")
          [ "$first" = 1 ] || prune_worktree "$repo" "$path" "$branch" "$locked" </dev/null
          first=0 path="" branch="" locked=0
          ;;
      esac
    done
  }
done
