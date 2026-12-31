#!/usr/bin/env bash
# The CNB releases API must already know target_commitish before creating a draft.
set -euo pipefail
[[ "$GITHUB_REPOSITORY" == XiaoheiCloud/xiaoheiFS-Plugins ]]
: "${CNB_TOKEN:?CNB_TOKEN must be configured for plugin-release}"
export GIT_TERMINAL_PROMPT=0
GIT_ASKPASS=$(mktemp)
export GIT_ASKPASS
trap 'rm -f "$GIT_ASKPASS"' EXIT
cat >"$GIT_ASKPASS" <<'ASK'
#!/bin/sh
case "$1" in
  *Username*) echo cnb ;;
  *cnb.cool*) printf '%s\n' "$CNB_TOKEN" ;;
  *) exit 1 ;;
esac
ASK
chmod 700 "$GIT_ASKPASS"
destination=https://cnb.cool/XiaoheiCloud/Plugins.git
# Never move an existing tag or force-push the mirror. Only publish sources
# reachable from the official main branch, including earlier tags on recovery.
main=refs/remotes/origin/main
git merge-base --is-ancestor "$GITHUB_SHA" "$main"
refs=("$main:refs/heads/main")
while read -r tag; do
  if [[ "$tag" =~ ^[a-z0-9_]+-v[0-9]+\.[0-9]+\.[0-9]+(-beta\.[0-9]+)?$ ]]; then
    refs+=("refs/tags/$tag:refs/tags/$tag")
  fi
done < <(git tag --merged "$main")
git -c credential.helper= push "$destination" "${refs[@]}"
