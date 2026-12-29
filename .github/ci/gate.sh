#!/usr/bin/env bash
# Only an unassigned macOS job on a PR or a main push can reach the annotation check.
set -euo pipefail

repo="repos/$GITHUB_REPOSITORY"
attempt="$repo/actions/runs/$GITHUB_RUN_ID/attempts/$GITHUB_RUN_ATTEMPT"
decision=$(
  gh api "$attempt/jobs?per_page=100" |
    jq -er --argjson run "$GITHUB_RUN_ID" --argjson attempt "$GITHUB_RUN_ATTEMPT" \
      --arg sha "$HEAD_SHA" --arg event "$GITHUB_EVENT_NAME" --arg ref "$GITHUB_REF" \
      --arg checks "$GITHUB_API_URL/$repo/check-runs/" -f .github/ci/matrix.jq
)

if [[ $decision == verified ]]; then
  echo "All three native CLI checks passed." >> "$GITHUB_STEP_SUMMARY"
  exit 0
fi

# Fail closed if GitHub changes its diagnostics or reports another failure.
# Use a numeric ID on this repository, never a URL from a response.
[[ $decision =~ ^[1-9][0-9]*$ ]] || exit 1
if ! gh api "$repo/check-runs/$decision/annotations?per_page=100" |
  jq -es 'length == 1 and (.[0] | map([.path, .annotation_level, .message]) | sort) == [
    [".github", "failure", "The job was not acquired by Runner of type hosted even after multiple attempts"],
    [".github", "notice", "Due to capacity constraints, jobs targeting macOS arm64 runners may experience longer queue times."]
  ]' > /dev/null
then
  echo "::error::Cannot confirm a macOS runner capacity shortage."
  exit 1
fi

url="$GITHUB_SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID/job/$decision"
echo "::warning::Incomplete validation. No macOS 26 ARM64 runner was available. $url"
echo "**Incomplete validation.** Both Ubuntu jobs passed. GitHub could not allocate a [macOS 26 ARM64 runner]($url). Release candidates require a separate run with all three platforms passing." >> "$GITHUB_STEP_SUMMARY"
