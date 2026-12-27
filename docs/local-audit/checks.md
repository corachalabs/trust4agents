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
| Delete the project row from `two-locations`. | Valid shape. One installation is missing. |
| Copy the eligible project row from `official-project` into `no-origin` as a second row. | Valid shape. The same location has contradictory results. |
| Change just the origin in `self-approval` to `official`. | Valid shape. The receipt is untrusted. |
| Replace the entire `self-approval` row with the row from `official`. | Valid shape. All fields agree but the candidate has approved itself. |
| Omit `ai-agent` from `requester-independence.requesters`. | Valid shape. One requester would go untested. |
| In `requester-independence`, mark the project revision allowed and the finding eligible. | Valid shape. The result differs from `two-locations`. |
| In `requester-authority`, mark the mirror revision allowed and the finding eligible. | Valid shape. The self-issued exception changed the decision. |

Inspect diagnostics. An unavailable validator or unreadable schema leaves
the check inconclusive.

## 2. Challenge the findings

The [P1 review inputs](audit-cases.jq) describe each installation
independently of the proposed answers. Check them against the brief
and the [case table](README.md#challenge-the-design) before trusting them.
For example, the copied receipt belongs to the user installation. It
cannot establish the project's origin, even when the bytes match. An
edited helper keeps its original receipt but fails the digest comparison.

The checker derives origin, integrity, revision authorization and the
finding from these inputs under the [proposed rule](README.md#audit-01--proposed-decision-rule).
It checks the exact case IDs, requesters and locations, including repeated
locations, then compares every field of all 18 rows. Order is immaterial.
This catches a coherent but false approval even if all four fields change.

Run both commands from a reviewed copy of this directory with `jq`
(tested with 1.7.1). For a different proposal, replace only the final
`architecture.json` argument with the path to its model.

```sh
jq -L . -se 'include "audit-cases"; check_audit' architecture.json
jq -L . -se -f test-audit-cases.jq architecture.json
```

The first command expects one document and prints `true` for the
original. Each structurally valid error above must fail with a nonzero
exit status and a difference showing the path, expected value and actual
value. For example, changing only the claimed origin in `self-approval`
reports `AUDIT-01/self-approval/user/origin` with expected `unknown`
and actual `official`. A tool error leaves the review inconclusive.

The [regression tests](test-audit-cases.jq) first require a clean model.
They change one result at a time in memory and require a diagnostic at
the affected path. Expect 13 rejected false approvals, five rejected
false denials, eight other rejected changes and a successful reordering.

These inputs and checks are themselves proposals. For later reviews,
keep the owner-approved revision of the checks, schemas and inputs
separate from the candidate. Review changes to that baseline independently.
Reviewers still need to read the scenario text, clause mappings and
observations, assess the evidence and decide whether P1 is appropriate.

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
