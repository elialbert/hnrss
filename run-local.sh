#!/usr/bin/env bash
# Update the feed from eli-desktop: pull, fetch, commit, push.
# Run hourly by systemd/hnrss.timer. Replaced the GitHub Actions schedule on
# 2026-12-11, because GitHub was starting only about 2 of its 24 daily runs.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

exec 9>"${XDG_RUNTIME_DIR:-/tmp}/hnrss.lock"
flock -n 9 || { echo "Another run holds the lock; skipping."; exit 0; }

git pull --rebase --quiet origin main
python3 fetch.py

git add feed.xml state.json
if git diff --quiet --cached; then
  echo "No changes."
  exit 0
fi
git commit --quiet -m "Update feed"
for delay in 5 15 45 0; do
  git push --quiet origin main && exit 0
  [ "$delay" = 0 ] && break
  echo "Push failed; retrying in ${delay}s."
  sleep "$delay"
  git pull --rebase --quiet origin main
done
exit 1
