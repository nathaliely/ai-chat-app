#!/usr/bin/env bash
# Create a new private GitHub repository for the current project and push all code/history to it.
# Requirements:
#   - git (https://git-scm.com/)
#   - GitHub CLI (gh) and authenticated: gh auth login
#
# Usage:
#   scripts/create_private_repo_github.sh --name new-repo-name [--owner my-org] [--visibility private|internal] [--description "My repo"]
#
# Examples:
#   scripts/create_private_repo_github.sh --name my-app
#   scripts/create_private_repo_github.sh --name my-app --owner my-org
#   scripts/create_private_repo_github.sh --name my-app --visibility private --description "Private clone"

set -euo pipefail

# Defaults
OWNER=""
NAME=""
VISIBILITY="private"
DESCRIPTION=""

die() {
  echo "Error: $*" >&2
  exit 1
}

have() { command -v "$1" >/dev/null 2>&1; }

# Parse args
while [[ $# -gt 0 ]]; do
  case "$1" in
    --owner)
      OWNER="${2:-}"; shift 2 ;;
    --name)
      NAME="${2:-}"; shift 2 ;;
    --visibility)
      VISIBILITY="${2:-}"; shift 2 ;;
    --description)
      DESCRIPTION="${2:-}"; shift 2 ;;
    -h|--help)
      sed -n '1,50p' "$0"; exit 0 ;;
    *)
      die "Unknown argument: $1" ;;
  esac
done

[[ -n "$NAME" ]] || die "--name is required"
[[ "$VISIBILITY" =~ ^(private|internal|public)$ ]] || die "--visibility must be one of: private, internal, public"

have git || die "git is required"
have gh || die "GitHub CLI (gh) is required. Install from https://cli.github.com/ and run: gh auth login"

# Ensure we're in a git repo
if ! git rev-parse --git-dir >/dev/null 2>&1; then
  echo "Initializing a new git repository..."
  git init
  git add -A
  git commit -m "Initial commit"
fi

# If origin exists and is different, rename it to avoid conflicts
if git remote get-url origin >/dev/null 2>&1; then
  echo "An 'origin' remote already exists. Renaming it to 'old-origin'..."
  git remote rename origin old-origin
fi

REPO_SLUG="$NAME"
if [[ -n "$OWNER" ]]; then
  REPO_SLUG="$OWNER/$NAME"
fi

# Build gh flags
VIS_FLAG="--$VISIBILITY"
DESC_FLAG=()
if [[ -n "$DESCRIPTION" ]]; then
  DESC_FLAG=(--description "$DESCRIPTION")
fi

echo "Creating GitHub repo: $REPO_SLUG ($VISIBILITY)"
# --source=. sets this directory as the repo; --remote=origin sets remote name; --push pushes the current default branch
gh repo create "$REPO_SLUG" "$VIS_FLAG" "${DESC_FLAG[@]}" --source=. --remote=origin --push --confirm

echo "Repository created and code pushed."
echo "Remote 'origin' set to: $(git remote get-url origin)"
echo "Done."