#!/usr/bin/env bash
set -euo pipefail

# Usage:
#   bash scripts/push_to_github.sh https://github.com/USER/REPO.git
#   bash scripts/push_to_github.sh   (uses existing origin remote if already set)

REMOTE_URL="${1:-}"
COMMIT_MSG="${2:-Initial commit: FedLiver repo structure, client splits, and Zenodo link}"

if [ ! -f ".gitignore" ] || [ ! -d "data" ]; then
  echo "Error: Run this script from the root FedLiver/ directory."
  exit 1
fi

if [ ! -d ".git" ]; then
  git init
  git branch -M main
fi

if [ -n "$REMOTE_URL" ]; then
  if git remote get-url origin >/dev/null 2>&1; then
    git remote set-url origin "$REMOTE_URL"
  else
    git remote add origin "$REMOTE_URL"
  fi
elif ! git remote get-url origin >/dev/null 2>&1; then
  echo "Usage: bash scripts/push_to_github.sh <GITHUB_REPO_URL> [COMMIT_MSG]"
  exit 1
fi

# Stage template, data splits, scripts, and any R/Python/Jupyter files
git add .gitignore README.md requirements.txt data/ models/ scripts/ src/
git add *.R *.py *.ipynb 2>/dev/null || true

if ! git diff --cached --quiet; then
  git commit -m "$COMMIT_MSG"
fi

git push -u origin main
