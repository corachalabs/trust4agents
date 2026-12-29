# The matrix result alone does not identify which runner failed.
def job($runner):
  map(select(.name == "CLI and isolated install (\($runner))"
             and .labels == [$runner])) |
  if length == 1 then .[0] else error("Expected one job for \($runner)") end;

def passed:
  .conclusion == "success" and
  all(.steps[]; .conclusion == "success") and
  ([.steps[].name] |
    index("Prepare the pinned Rust toolchain and locked dependencies") != null and
    index("Check formatting, lint, test and install the CLI") != null);

# A manual candidate check on main must stay strict.
def permits_incomplete_coverage:
  $event == "pull_request" or ($event == "push" and $ref == "refs/heads/main");

if .total_count != (.jobs | length) then error("Incomplete job list") end |
[.jobs[] | select(.name != "ci-gate" and .name != "release-gate")] |
if length != 3 or any(.[];
    .run_id != $run or .run_attempt != $attempt or .head_sha != $sha or
    .status != "completed")
then error("Expected three completed jobs for this revision and attempt") end |
if (job("ubuntu-26.04") | passed | not) or (job("ubuntu-26.04-arm") | passed | not)
then error("Both Ubuntu checks must pass") end |
job("macos-26-intel") |
if passed then "verified"
elif permits_incomplete_coverage and .conclusion == "cancelled" and
     .runner_id == 0 and .runner_name == "" and .steps == [] and
     (.id | type) == "number" and
     .check_run_url == ($checks + (.id | tostring))
then .id
else error("macOS did not pass and is ineligible for a capacity exception")
end
