#!/bin/bash
# Switch clean, merged checkouts to their default branch and fast-forward them.
#
# Works on the given directory when it is a repo, otherwise on every repo
# directly inside it. A checkout with uncommitted changes, a detached HEAD or
# an unmerged branch stays where it is. Never stashes, rebases or merges.
#
# Usage: update-checkouts.sh [--dry-run] [directory]
set -u

. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"
parse_args "$@"

list_repos "$root" | while read -r repo; do
  name=$(basename "$repo")
  prepare_repo "$repo" || continue

  branch=$(git -C "$repo" branch --show-current)
  if [ -z "$branch" ]; then
    echo "$name: detached HEAD, left alone"
    continue
  fi
  if [ -n "$(git -C "$repo" status --porcelain)" ]; then
    echo "$name: on $branch with uncommitted changes, left alone"
    continue
  fi

  if [ "$branch" != "$default" ]; then
    if ! is_ancestor_of_default "$repo" "$branch" && ! is_squash_merged "$repo" "$branch"; then
      echo "$name: on $branch, not merged into $default, left alone"
      continue
    fi
    if [ "$dry_run" = 1 ]; then
      echo "$name: would switch from $branch to $default and fast-forward"
      continue
    fi
    if ! git -C "$repo" switch -q "$default" 2>/dev/null; then
      echo "$name: could not switch from $branch to $default"
      continue
    fi
    echo "$name: switched from $branch to $default"
  fi

  behind=$(git -C "$repo" rev-list --count "HEAD..refs/remotes/origin/$default")
  if [ "$behind" = 0 ]; then
    echo "$name: $default up to date at $(git -C "$repo" rev-parse --short HEAD)"
  elif [ "$dry_run" = 1 ]; then
    echo "$name: $default is $behind commits behind"
  elif git -C "$repo" merge -q --ff-only "refs/remotes/origin/$default" >/dev/null 2>&1; then
    echo "$name: $default pulled $behind commits, now at $(git -C "$repo" rev-parse --short HEAD)"
  else
    echo "$name: $default cannot fast-forward, left alone"
  fi
done
