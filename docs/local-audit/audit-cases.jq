# Review inputs for the fictional P1 policy. No input comes from a proposed
# result. Only independent manifests appear in "reference".
def p1_scenarios:
  {receipt: {issuer: "installer", location: "user", channel: "official", revision: "R"},
   reference: "D", observed: "D"} as $user
  | ($user | .receipt.location = "project") as $project
  | ($project | .receipt.channel = "mirror") as $mirror
  | {user: $user, project: $mirror} as $both
  | ($user | .observed = "edited") as $edited
  | {
    "official": {user: $user},
    "two-locations": $both,
    "requester-independence": $both,
    "official-project": {user: $user, project: $project},
    "no-origin": {project: ($project | .receipt = null)},
    "copied-receipt": {project: $user},
    "edited-helper": {user: $edited},
    "self-approval": {user: ($user | .receipt.issuer = "candidate" | .reference = null)},
    "requester-authority": {project: $mirror},
    "no-reference": {user: ($user | .reference = null)},
    "denied-no-reference": {project: ($mirror | .reference = null)},
    "other-revision": {user: ($user | .receipt.revision = "S"
                                   | .reference = "digest-S" | .observed = "digest-S")},
    "unstable-read": {user: ($user | .observed = null)},
    "after-report": {user: $edited},
    "loaded-context": {project: $mirror}
  };

def expected_requesters($id):
  if $id == "requester-independence" then ["ai-agent", "ci", "human"]
  elif $id == "requester-authority" then ["ai-agent"]
  else [] end;

def expected_row($location):
  (if .receipt.issuer == "installer" and .receipt.location == $location
   then .receipt.channel else "unknown" end) as $origin
  | (if .reference == null or .observed == null then "unknown"
     elif .reference == .observed then "match"
     else "mismatch" end) as $integrity
  | (if $origin == "unknown" then "unknown"
     elif $origin == "mirror" or .receipt.revision == "S" then "denied"
     elif $origin == "official" and .receipt.revision == "R" then "allowed"
     else "unknown" end) as $authorization
  | (if $authorization == "denied" or $integrity == "mismatch" then "ineligible"
     elif $authorization == "allowed" and $integrity == "match" then "eligible"
     else "indeterminate" end) as $finding
  | {location: $location, origin: $origin, integrity: $integrity,
     "revision-authorization": $authorization, finding: $finding};

def difference($path; $expected; $actual):
  if $expected != $actual then {path: $path, expected: $expected, actual: $actual}
  else empty end;

# Compare location lists before indexing rows so duplicates cannot disappear.
def audit_differences:
  .controls["AUDIT-01"].requirements[0].config.cases as $cases
  | p1_scenarios as $facts
  | [
      difference("AUDIT-01/cases"; ($facts | keys); ($cases | keys)),
      (($facts | keys[]) as $id
       | "AUDIT-01/\($id)" as $path
       | $cases[$id] as $case
       | ($case.then.rows // []) as $rows
       | ($facts[$id] | keys) as $locations
       | difference("\($path)/requesters"; expected_requesters($id); (($case.requesters // []) | sort)),
         difference("\($path)/locations"; $locations; ($rows | map(.location) | sort)),
         ($locations[] as $location
          | ($facts[$id][$location] | expected_row($location)) as $expected
          | ($rows[] | select(.location == $location)) as $row
          | ($expected | keys[]) as $field
          | difference("\($path)/\($location)/\($field)"; $expected[$field]; $row[$field])))
    ];

def one_model:
  if length == 1 then .[0] else error("Expected one CALM document") end;

def check_audit:
  one_model | audit_differences
  | if length == 0 then true else error(tojson) end;
