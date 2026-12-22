#!/usr/bin/env bash
# Commits and pushes any changes in this folder to GitHub.
# Run every 5 minutes by the systemd user timer stationeers-autopush.timer.
# Check its log with:  journalctl --user -u stationeers-autopush -n 20
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
export GIT_TERMINAL_PROMPT=0
exec 9>.git/autopush.lock
flock -n 9 || exit 0

git add -A
if ! git diff --cached --quiet; then
    files="$(git diff --cached --name-only | head -5 | paste -sd ', ')"
    git commit -q -m "Update ${files}"
fi

# Push if we are ahead; if GitHub has commits we lack, rebase onto them first
if [ -n "$(git log origin/main..HEAD --oneline 2>/dev/null)" ]; then
    git push -q origin main || { git pull -q --rebase origin main && git push -q origin main; }
fi
