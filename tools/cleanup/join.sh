#!/bin/bash
# Brings a branch with work of its own over the clean-up (English and keyboard only), without conflicts that are none.
#   1. git merge 3aed80c93      (batch 30, the last one before the clean-up); solve what conflicts, commit
#   2. bash tools/cleanup/join.sh <hub>      (get this file with: git checkout <hub> -- tools/cleanup)
# It runs the script on the branch, puts the result as ONE commit on the script's own commit of batch 30, merges the hub into that, and keeps the
# branch's history as a second parent. If the merge stops: solve it, commit, then: git merge -s ours --no-edit <the hash it printed>
set -e
SCRIPTED=675967622
HUB=$1
[ -n "$HUB" ] || { echo "which hub?"; exit 1; }
[ -z "$(git status --short -uno | grep -v 'tools/cleanup')" ] || { echo "commit your work first"; exit 1; }
BRANCH=$(git rev-parse --abbrev-ref HEAD)
OLD=$(git rev-parse HEAD)
git merge-base --is-ancestor 3aed80c93 HEAD || { echo "merge 3aed80c93 first"; exit 1; }
python3 tools/cleanup/english_keyboard.py --write
grep -A40 "^## " tools/cleanup/LEFT.md || true
rm -f tools/cleanup/LEFT.md
git add -A
ONE=$(git commit-tree "$(git write-tree)" -p $SCRIPTED -m "$BRANCH, words and keyboard as on the hub")
git reset -q --hard "$ONE"
echo "your branch before: $OLD"
git merge --no-edit "$HUB"
git merge -s ours --no-edit "$OLD"
echo "done; look at the places named above, import, test"
