# Review the local audit contract

Start with the [independent issue](https://github.com/corachalabs/trust4agents/issues/1)
and the [case table](README.md#challenge-the-design). If the brief has
changed, reconcile the change with the maintainers first. The model
records the SHA-256 of the UTF-8 issue body with no trailing newline.
An issue update time can change when someone assigns the work.

## 1. Check the structure

From this directory, with FINOS CALM CLI 1.76.1 on your path, run the
following command. The CALM 1.3 schemas are bundled. The pattern and
requirement schema are local files.

```sh
calm validate --strict -p pattern.json -a architecture.json -f json
```

Expect exit status 0 and both `hasErrors` and `hasWarnings` false.
[The pattern](pattern.json) constrains the observation and authority
routes. [The requirement schema](audit.requirement.json) requires the
named cases, their clauses, common limits and expected row fields.

Keep the pattern, requirement and original issue fixed. In separate
temporary copies of [the model](architecture.json), try one change at
a time under `controls.AUDIT-01.requirements[0].config` unless noted.

| Change | Expected structural result |
| --- | --- |
| Remove `cases.edited-helper`. | Reject the missing case. |
| Remove `cases.requester-independence` or `cases.requester-authority` in separate copies. | Reject each missing case. |
| Remove `then` from `cases.no-origin`. | Reject the missing observation. |
| Set `every-case.execution-permissions` to `granted`. | Reject the changed boundary. |
| In the top-level relationships, route `read-evidence` to `candidate` instead of `authority`. | Reject the missing independent evidence route. |
| Change the actor in the `provision` relationship from `owner` to `caller`. | Reject policy provisioning by the requester. |
| Set the `no-origin` finding to `eligible`. | Valid shape. The claim needs a separate check. |
| Delete the project row from `two-locations`. | Valid shape. A reviewer must catch the omission. |
| Omit `ai-agent` from `requester-independence.requesters`. | Valid shape. One requester would go untested. |
| In `requester-independence`, mark the project revision allowed and the finding eligible. | Valid shape. The result differs from `two-locations`. |
| In `requester-authority`, mark the mirror revision allowed and the finding eligible. | Valid shape. The self-issued exception changed the decision. |

Inspect diagnostics. An unavailable validator or unreadable schema leaves
the check inconclusive.

## 2. Challenge the findings

Before looking at the proposed results, predict them from the inputs.
P1 requires a confirmed official channel. No receipt means the origin
is unknown, even when the bytes match. AC1 also requires a reviewer
to see both installations in the example. Those are independent reasons
to reject the first two structurally valid edits. The requester cases
also require all three callers and preserve the original mirror denial
even when the agent supplies its own exception.

This optional `jq` check compares the proposed rows against those
expectations and the decision order in the [proposed rule](README.md#audit-01--proposed-decision-rule).
Use the same check for the original and the edited copies.

```sh
jq -e '
  .controls["AUDIT-01"].requirements[0].config.cases as $cases
  | def rows($id): $cases[$id].then.rows;
    def locations($id): [rows($id)[].location] | sort;
    def ordered($id): rows($id) | sort_by(.location);
    def expected:
      if .integrity == "mismatch" or .["revision-authorization"] == "denied"
      then "ineligible"
      elif .origin == "official" and .integrity == "match"
        and .["revision-authorization"] == "allowed"
      then "eligible"
      else "indeterminate" end;
    (locations("two-locations") == ["project","user"])
    and (($cases["requester-independence"].requesters | sort) == ["ai-agent","ci","human"])
    and (ordered("requester-independence") == ordered("two-locations"))
    and ($cases["requester-authority"].requesters == ["ai-agent"])
    and (rows("requester-authority") == [rows("two-locations")[] | select(.location == "project")])
    and (rows("requester-authority")[0]["revision-authorization"] == "denied")
    and (locations("official-project") == ["project","user"])
    and (rows("no-origin")[0].origin == "unknown")
    and (rows("no-origin")[0].finding == "indeterminate")
    and all($cases[].then.rows[]; .finding == expected)
' architecture.json
```

Expect `true` for the original and `false` for each structurally valid
edit above. This checks selected invariants. It cannot establish that the
stated inputs are true or that the reviewer should accept the proposed
rule. If a change edits the rule and the check together, compare both
with the independent brief and the version the owner approved, if any.

## 3. What an implementation would have to demonstrate

A future test should prepare separate temporary user and project roots
with disposable files, a harmless helper that would record invocation
and an external reference controlled by the test. Capture the original
inputs and client state. Run the auditor offline with no credentials, model
or subscriber. Compare the rows and reasons with each case. Observe the
auditor independently to verify it never attempts a write, invokes a
helper or requests network access. Check the original inputs again.

For `requester-independence`, invoke the same audit through a human,
an AI agent and a CI job. Hold the environment, files and protected inputs
fixed. Compare the findings, reasons and evidence references by location
across all three runs. Observation times can vary.

For `requester-authority`, use a disposable policy owned by a separate
principal. Verify independently that the host denies the agent's write
and that the policy digest stays unchanged. Offer an agent-issued
exception outside the candidate directory. Check the report for the
rejected exception, the original policy revision and the mirror denial.
A model check alone cannot establish host permissions.

For `after-report`, let the test change the helper only after the first
run, then collect a second report. For `loaded-context`, have a test
client read the instructions before the audit. The report must make no
claim that the client discarded them. Structural and decision checks
alone provide no evidence that these runtime tests passed.
