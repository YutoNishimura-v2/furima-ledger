#!/usr/bin/env bash
set -euo pipefail

commit_message="${1:?commit message required}"
log_file="${2:-}"

if [ -n "$log_file" ]; then
  mkdir -p "$(dirname "$log_file")"
  log_file="$(cd "$(dirname "$log_file")" && pwd)/$(basename "$log_file")"
  : > "$log_file"
fi

log_cmd() {
  if [ -n "$log_file" ]; then
    "$@" 2>&1 | tee -a "$log_file"
  else
    "$@"
  fi
}

auth=$(printf 'x-access-token:%s' "$GITHUB_TOKEN" | base64 | tr -d '\n')
echo "::add-mask::$auth"
export CI_SHOTS_HTTP_HEADER="Authorization: Basic $auth"

cd tmp/ci-shots
log_cmd git init --initial-branch=ci-shots
log_cmd git add -- .
log_cmd git -c user.name=github-actions -c 'user.email=41898282+github-actions[bot]@users.noreply.github.com' \
  commit -m "$commit_message"
log_cmd git --config-env=http.extraHeader=CI_SHOTS_HTTP_HEADER push --force \
  "${GITHUB_SERVER_URL}/${GITHUB_REPOSITORY}.git" HEAD:refs/heads/ci-shots
