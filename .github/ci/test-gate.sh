#!/usr/bin/env bash
# Exercise the real entry point without a network connection or a token.
set -euo pipefail

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export GITHUB_REPOSITORY=example/project GITHUB_RUN_ID=42 GITHUB_RUN_ATTEMPT=2
export GITHUB_API_URL=https://api.example.invalid GITHUB_SERVER_URL=https://example.invalid
export HEAD_SHA=abc GITHUB_STEP_SUMMARY="$tmp/summary"

gh() {
  case "$*" in
    'api repos/example/project/actions/runs/42/attempts/2/jobs?per_page=100')
      echo "$JOBS" ;;
    'api repos/example/project/check-runs/3/annotations?per_page=100')
      echo "$ANNOTATIONS"
      return "$API_STATUS" ;;
    *) return 1 ;;
  esac
}
export -f gh

matrix=$(jq -nc '
  def success($label):
    {name: "CLI and isolated install (\($label))", labels: [$label],
     run_id: 42, run_attempt: 2, head_sha: "abc", status: "completed",
     conclusion: "success", runner_id: 1, runner_name: "hosted", steps: [
       {name: "Prepare the pinned Rust toolchain and locked dependencies", conclusion: "success"},
       {name: "Check formatting, lint, test and install the CLI", conclusion: "success"}
     ]};
  {total_count: 4, jobs: [
    success("ubuntu-26.04"), success("ubuntu-26.04-arm"),
    success("macos-26-intel"), {name: "ci-gate", status: "in_progress"}
  ]}')
cancelled=$(jq -c '.jobs[2] += {
  id: 3, check_run_url: "https://api.example.invalid/repos/example/project/check-runs/3",
  runner_id: 0, runner_name: "", steps: [], conclusion: "cancelled"
}' <<< "$matrix")
capacity='[
  {"path":".github","annotation_level":"notice","message":"Due to capacity constraints, jobs targeting macOS arm64 runners may experience longer queue times."},
  {"path":".github","annotation_level":"failure","message":"The job was not acquired by Runner of type hosted even after multiple attempts"}
]'

check() {
  local expected=$1 jobs=$2 change=$3 annotations=${4:-[]} actual=blocked
  JOBS=$(jq -ce "$change" <<< "$jobs")
  export JOBS
  : > "$GITHUB_STEP_SUMMARY"
  if ANNOTATIONS=$annotations API_STATUS=${5:-0} \
      bash .github/ci/gate.sh > "$tmp/log" 2>&1; then
    actual=unknown
    if grep -q '^All three' "$GITHUB_STEP_SUMMARY"; then actual=verified; fi
    if grep -q '^::warning::Incomplete' "$tmp/log" &&
       grep -q 'Incomplete validation.*runs/42/job/3' "$GITHUB_STEP_SUMMARY"; then
      actual=incomplete
    fi
  fi
  if [[ $actual != "$expected" ]]; then
    echo "Expected $expected, got $actual for $GITHUB_EVENT_NAME $GITHUB_REF $change" >&2
    cat "$tmp/log" >&2
    exit 1
  fi
}

check_integration() {
  export GITHUB_EVENT_NAME=$1 GITHUB_REF=$2
  check verified "$matrix" .
  check incomplete "$cancelled" . "$capacity"
  check blocked "$cancelled" . '[]'
  check blocked "$cancelled" . '[{"message":"Cancelled by user"}]'
  check blocked "$cancelled" . "$(jq '.[0:1]' <<< "$capacity")"
  check blocked "$cancelled" . "$(jq '. + [{}]' <<< "$capacity")"
  check blocked "$cancelled" . 'invalid JSON'
  check blocked "$cancelled" . "$capacity" 1
  for change in \
    '.jobs[0].conclusion = "failure"' \
    '.jobs[1].conclusion = "cancelled"' \
    '.jobs[1].steps[1].conclusion = "skipped"' \
    '.jobs[2].conclusion = "failure"' \
    '.jobs[2].conclusion = "timed_out"' \
    '.jobs[2].runner_id = 1' \
    '.jobs[2].steps = [{}]' \
    '.jobs[2].head_sha = "old"' \
    '.jobs[2].run_id = 41' \
    '.jobs[2].run_attempt = 1' \
    '.jobs[2].check_run_url = "wrong"' \
    '.jobs[2].labels = ["another-runner"]' \
    '.jobs[0] = .jobs[1]' \
    'del(.jobs[0]) | .total_count = 3' \
    '.total_count = 5'; do
    check blocked "$cancelled" "$change" "$capacity"
  done
  check blocked "$matrix" '.jobs[2].conclusion = "failure"' "$capacity"
  # A tolerated job can report success even when a required step did not pass.
  for change in \
    '.jobs[2].steps[0].conclusion = "failure"' \
    '.jobs[2].steps[1].conclusion = "failure"' \
    '.jobs[2].steps[1].conclusion = "cancelled"' \
    '.jobs[2].steps[1].conclusion = "skipped"' \
    'del(.jobs[2].steps[1])'; do
    check blocked "$matrix" "$change" "$capacity"
  done
  check blocked "$cancelled" '.jobs[2].conclusion = "success"' "$capacity"
}

check_strict() {
  export GITHUB_EVENT_NAME=$1 GITHUB_REF=$2
  local gate='.jobs[3].name = "release-gate"'
  check verified "$matrix" "$gate"
  check blocked "$cancelled" "$gate" "$capacity"
  check blocked "$matrix" "$gate | .jobs[2].conclusion = \"failure\""
  check blocked "$matrix" "$gate | .jobs[2].steps[1].conclusion = \"failure\""
}

check_integration pull_request refs/pull/42/merge
check_integration push refs/heads/main
check_strict push refs/tags/v1.0.0
check_strict push refs/tags/main
check_strict workflow_dispatch refs/heads/main
check_strict workflow_dispatch refs/tags/v1.0.0
check_strict release refs/tags/v1.0.0
check_strict push refs/heads/maintenance
echo "CI gate checks passed."
