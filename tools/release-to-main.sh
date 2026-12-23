#!/usr/bin/env bash
# Releases dev to main (production).
#   bash tools/release-to-main.sh
# 1. Merges dev into main, without committing yet.
# 2. Runs npm test and npm run test:e2e on the result; stops if anything fails
#    (nothing is committed or pushed then).
# 3. Commits and pushes main (Cloudflare Pages publishes it).
# 4. Brings dev up to date with main, so both hold the same files.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
[ "$(git branch --show-current)" = dev ] || { echo "Run this on the dev branch."; exit 1; }
git diff --quiet && git diff --cached --quiet || { echo "Commit or stash your changes first."; exit 1; }
git fetch -q origin
git merge --ff-only -q origin/dev
if git merge-base --is-ancestor dev origin/main; then echo "Nothing to release: main already has everything on dev."; exit 0; fi
git checkout -q main
git merge --ff-only -q origin/main
if ! git merge --no-ff --no-commit -q dev; then
  echo "Merge conflicts:"; git diff --name-only --diff-filter=U
  echo "Undo with: git merge --abort && git checkout dev. Then merge main into dev, resolve them there, and release again."
  exit 1
fi
npm ci --no-audit --no-fund >/dev/null
if ! npm test || ! npm run test:e2e; then
  echo "Tests failed: nothing committed or pushed. Undo with: git merge --abort && git checkout dev && npm ci"
  exit 1
fi
git commit -q -m "Release dev to main"
release="$(git rev-parse HEAD)"
git push -q origin main
git checkout -q dev
git merge --ff-only -q main
git push -q origin dev
echo "Released ${release:0:7} to main; dev is up to date with it."
