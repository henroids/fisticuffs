#!/usr/bin/env bash
# Go to an earlier build, or back to the newest, then build as usual.
#
#   bash scripts/use_version.sh 3        # build 3
#   bash scripts/use_version.sh latest   # the newest
#   bash scripts/use_version.sh          # list the builds
#
# Build N is the newest commit on main whose message starts with "vN" ("v3: ...").
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

# In a function: git replaces this file while it runs.
main() {
    local want="${1:-}" commit
    git fetch -q origin main
    if [ -z "$want" ]; then
        git log FETCH_HEAD --format='%h %ad %s' --date=short |
            grep -E '^[0-9a-f]+ [0-9-]+ v[0-9]+([: ]|$)' || echo "No numbered builds yet."
        exit 0
    fi
    if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
        echo "There are local changes to these files; nothing was switched:"
        git status --short --untracked-files=no
        exit 1
    fi
    if [ "$want" = latest ]; then
        git checkout -q main
        git merge -q --ff-only FETCH_HEAD
    else
        want="${want#v}"
        [[ "$want" =~ ^[0-9]+$ ]] || { echo "usage: bash scripts/use_version.sh <number>|latest"; exit 1; }
        commit="$(git log FETCH_HEAD --format='%h %s' | awk -v v="v$want" \
            '!found && ($2 == v || $2 == v ":") {print $1; found = 1}')"
        [ -n "$commit" ] || { echo "There is no build $want."; exit 1; }
        git -c advice.detachedHead=false checkout -q "$commit"
        echo "Back to the newest later: git checkout main && git pull"
    fi
    echo "Now on: $(git log -1 --format='%h %s' | cut -c1-90)"
    echo "Build it with: bash scripts/build.sh"
    exit 0
}
main "$@"
