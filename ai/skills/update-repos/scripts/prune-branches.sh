#!/bin/bash
# Delete stale local branches.
#
# Works on the given directory when it is a repo, otherwise on every repo
# directly inside it. A branch is stale when its upstream is gone or it is
# fully merged into the default branch, and it holds no commit that never
# landed. The current branch and branches checked out in a worktree are never
# touched.
#
# Usage: prune-branches.sh [--dry-run] [directory]
set -u

. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
parse_args "$@"

list_repos "$root" | while read -r repo; do
  name=$(basename "$repo")
  prepare_repo "$repo" || continue
  current=$(git -C "$repo" branch --show-current)
  checked_out=$(git -C "$repo" worktree list --porcelain | sed -n 's#^branch refs/heads/##p')

  git -C "$repo" for-each-ref --format='%(refname:lstrip=2) %(upstream:track)' refs/heads |
  while read -r branch track; do
    [ "$branch" = "$default" ] && continue
    [ "$branch" = "$current" ] && continue
    merged=0
    is_ancestor_of_default "$repo" "$branch" && merged=1
    [ "$merged" = 1 ] || [ "$track" = "[gone]" ] || continue
    if printf '%s\n' "$checked_out" | grep -Fqx -- "$branch"; then
      echo "$name: $branch kept, checked out in a worktree"
      continue
    fi
    if [ "$merged" = 0 ] && ! is_squash_merged "$repo" "$branch"; then
      echo "$name: $branch kept, upstream gone but it has commits that never landed on $default"
      continue
    fi
    if [ "$dry_run" = 1 ]; then
      echo "$name: $branch would be deleted"
    else
      git -C "$repo" branch -D -q "$branch" && echo "$name: $branch deleted"
    fi
  done
done
