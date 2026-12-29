# Shared helpers for the update-repos scripts. Sourced, never run directly.

# Reads --dry-run and an optional directory into $dry_run and $root.
parse_args() {
  dry_run=0
  root=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --dry-run) dry_run=1 ;;
      -*) echo "unknown option: $1" >&2; exit 2 ;;
      *) root="$1" ;;
    esac
    shift
  done
  root="${root:-$(pwd)}"
  [ -d "$root" ] || { echo "not a directory: $root" >&2; exit 2; }
  root=$(cd "$root" && pwd -P)
}

# Prints the repos to work on, one per line: the directory itself when it is a
# repo, otherwise every repo directly inside it, hidden directories included.
# Linked worktrees are skipped, their .git is a file.
list_repos() {
  local dir
  if [ -d "$1/.git" ]; then
    echo "$1"
    return
  fi
  for dir in "$1"/*/ "$1"/.[!.]*/; do
    [ -d "${dir}.git" ] && echo "${dir%/}"
  done
}

# Fetches origin and sets $default to its default branch. Prints the reason
# and fails when the repo cannot be updated.
prepare_repo() {
  local repo="$1" name
  name=$(basename "$repo")
  if ! git -C "$repo" remote get-url origin >/dev/null 2>&1; then
    echo "$name: no origin remote, skipped"
    return 1
  fi
  if ! git -C "$repo" fetch -q --prune origin 2>/dev/null; then
    echo "$name: fetch failed, skipped"
    return 1
  fi
  default=$(git -C "$repo" symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null | sed 's#^origin/##')
  [ -n "$default" ] || default=main
  if ! git -C "$repo" rev-parse -q --verify "refs/remotes/origin/$default" >/dev/null; then
    echo "$name: origin has no $default branch, skipped"
    return 1
  fi
}

# Succeeds when every commit on the branch is already in the default branch.
is_ancestor_of_default() {
  git -C "$1" merge-base --is-ancestor "refs/heads/$2" "refs/remotes/origin/$default" 2>/dev/null
}

# Succeeds when the branch was squashed or rebased into the default branch: a
# pull request merged into it contains the branch tip, or every patch is
# already there. The tip is compared with the head the pull request had, since
# commits added after the merge are work that never landed.
is_squash_merged() {
  local repo="$1" branch="$2" tip head
  tip=$(git -C "$repo" rev-parse "refs/heads/$branch")
  if command -v gh >/dev/null 2>&1; then
    for head in $(cd "$repo" && gh pr list --head "$branch" --base "$default" --state merged --json headRefOid --jq '.[].headRefOid' 2>/dev/null </dev/null); do
      [ "$head" = "$tip" ] && return 0
      git -C "$repo" merge-base --is-ancestor "$tip" "$head" 2>/dev/null && return 0
    done
  fi
  # git cherry leaves merge commits out, so it cannot vouch for a branch with one
  [ -z "$(git -C "$repo" rev-list --merges "refs/remotes/origin/$default..refs/heads/$branch")" ] || return 1
  ! git -C "$repo" cherry "refs/remotes/origin/$default" "refs/heads/$branch" 2>/dev/null | grep -q '^+'
}
