include "audit-cases";

def cases: .controls["AUDIT-01"].requirements[0].config.cases;
def approved_project: cases["official-project"].then.rows[] | select(.location == "project");

def expect_difference($path):
  audit_differences as $issues
  | if any($issues[]; .path == $path) then $path
    else error("Expected a difference at \($path), got \($issues)") end;

def expect_clean:
  audit_differences as $issues
  | if $issues == [] then . else error($issues | tojson) end;

# Replace one complete row at a time. Each replacement is internally
# consistent, so checking only the relationship between columns would pass.
def flip_rows($positive):
  [ (cases | keys[]) as $id
    | (cases[$id].then.rows | keys[]) as $index
    | cases[$id].then.rows[$index] as $row
    | select(($row.finding == "eligible") == $positive)
    | cases[$id].then.rows[$index] =
        (if $positive then
           {location: $row.location, origin: "mirror", integrity: "match",
            "revision-authorization": "denied", finding: "ineligible"}
         else
           {location: $row.location, origin: "official", integrity: "match",
            "revision-authorization": "allowed", finding: "eligible"}
         end)
    | expect_difference("AUDIT-01/\($id)/\($row.location)/finding")
  ] | length;

one_model | expect_clean
| flip_rows(false) as $false_approvals
| flip_rows(true) as $false_denials
| [
    (cases["self-approval"].then.rows[0].origin = "official"
     | expect_difference("AUDIT-01/self-approval/user/origin")),
    (cases["no-origin"].then.rows += [approved_project]
     | expect_difference("AUDIT-01/no-origin/locations")),
    (cases["two-locations"].then.rows |= map(select(.location != "project"))
     | expect_difference("AUDIT-01/two-locations/locations")),
    (cases["official"].then.rows += [approved_project]
     | expect_difference("AUDIT-01/official/locations")),
    (cases["requester-independence"].requesters -= ["ai-agent"]
     | expect_difference("AUDIT-01/requester-independence/requesters")),
    (cases["requester-authority"].requesters = ["human"]
     | expect_difference("AUDIT-01/requester-authority/requesters")),
    (del(cases["edited-helper"]) | expect_difference("AUDIT-01/cases")),
    (cases["extra"] = cases.official | expect_difference("AUDIT-01/cases"))
  ] as $other
| (cases["requester-independence"].then.rows |= reverse
   | cases["requester-independence"].requesters |= reverse
   | expect_clean)
| if [$false_approvals, $false_denials, ($other | length)] != [13, 5, 8]
  then error("Unexpected regression coverage")
  else {false_approvals_rejected: $false_approvals, false_denials_rejected: $false_denials,
        other_changes_rejected: ($other | length), reordering_preserved: true}
  end
