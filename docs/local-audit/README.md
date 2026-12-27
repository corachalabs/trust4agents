# What can I establish before using a skill?

**Proposed design · [Issue #1](https://github.com/corachalabs/trust4agents/issues/1)**

A developer runs one local audit. Both copies of `deploy` match the same
reference package. The production policy accepts only the official channel.

| Installation | Evidence of acquisition | Integrity | Revision in production | Finding |
| --- | --- | --- | --- | --- |
| User copy | Official release | Match | Allowed | Eligible |
| Project copy | Excluded mirror | Match | Denied | Ineligible |
| Same project copy, receipt removed | Unknown | Match | Unknown | Indeterminate |

The first two rows belong to one audit. The last row is a second audit
with one changed input. Every row leaves execution permissions unassessed.
A reviewer can reproduce the reasoning below without installing software.

## Review boundary

The design brief is the body of issue #1 as read on 27 December 2026,
against [the initial checkout](https://github.com/corachalabs/trust4agents/tree/e7b24e7d3e5cbb8e9d3c5216c5aed7e93a5c085a).
The four references below follow the order of its acceptance criteria.
The body fingerprint and issue update time are in the [model](architecture.json).
Compare a later edit with that brief before treating it as equivalent.

| Clause | Required scope | What to challenge |
| --- | --- | --- |
| AC1 | Cover duplicate names, identical content from different sources, an edited helper and missing evidence. | Can changing one input affect the right row without hiding its neighbor? |
| AC2 | Separate origin, integrity, authorization of a revision and execution permissions. | Can the same revision be allowed while its local files differ? |
| AC3 | Keep policy, expected digests and evidence independent of the candidate. | Can a skill make itself eligible by including its own approval? |
| AC4 | Bound a preflight result in time. | Can an old report vouch for a later read or change a running session? |

The issue fixes the questions and requires a read-only, offline audit.
The following component split, rule ID, case keys and result names are
proposals for review using the [Arch4Agents method](https://github.com/corachalabs/arch4agents/blob/33268d1f37d3ade6625f55eb0b28e2fb06605b9f/skills/arch4agents/SKILL.md).
Project maintainers review contract changes. The deploying organization
controls its policy, evidence issuers and any exceptions. The auditor can
neither amend that policy nor approve a waiver.

## One decision per observed installation

```mermaid
flowchart LR
    D[Audit requester] -->|roots and environment| A[Local auditor]
    O[Policy owner] -->|provisions before audit| E[Protected local inputs]
    E -->|policy, references, receipts| A
    U[Untrusted skill directories] -->|inert file data| R[Inventory reader]
    R -->|location and observation| A
    A -->|per-location findings| D
```

Arrows here show data flow. [CALM relationships](architecture.json)
identify which actor initiates an interaction or which component reads
another. All audit components may run in one process.

The audit requester can be a human, an AI agent or an automated process
such as a CI job. The same inputs and policy produce the same findings
for all three. The auditor can run without an AI model.

1. **Observe.** Enumerate the requested locations. Keep the requested
   path and resolved target for each installation, even when two names
   or targets coincide. The inventory reader treats all skill files as
   data. It reports incomplete or unstable observations explicitly.
2. **Resolve independent inputs.** The auditor reads a policy revision
   for the requested environment, a reference manifest covering the
   complete package, and any trusted acquisition record for this
   installation. No network, account, model, event service or running
   client is required. The policy owner provisions the inputs beforehand.
3. **Compare at report time.** Use the installation binding to determine
   which acquisition record applies. Compare the observed files with the
   independent reference. Evaluate the recorded repository, skill subpath,
   exact revision and channel under the selected policy. Preserve the
   result of each check, even when another check already rules out use.
4. **Report.** Return the location, observation interval, environment,
   policy revision, evidence references, compared digests when available,
   result and reasons to the caller. The auditor never runs a helper,
   modifies the inputs, refreshes a catalog or changes client permissions.

### Where trust enters

The policy owner selects the policy, accepted issuers, reference and
installation record independently of the requester. The host must prevent
the requester from changing those inputs or redirecting the auditor to
replacements. The auditor rejects approvals that the requester issues
on its own behalf, even if stored outside the skill directory. If this
separation cannot be established, report the limitation and withhold
any positive finding.

A reference can establish content equality even when acquisition is
unknown. An acquisition record states what was installed and where it came
from. It must bind the installation, expected package, repository, subpath,
commit and channel. Copying that record to a different installation must
not transfer its authority. A name, Git remote, directory path or
self-declared publisher alone cannot prove acquisition. Later local edits
can invalidate integrity while the historical acquisition remains known.

### AUDIT-01 · Proposed decision rule

Under the sample policy, an installation is **eligible** only with a
confirmed origin, an allowed revision in this environment and a complete
content match. A known mismatch or explicit policy denial makes it
**ineligible**. Otherwise, a missing required fact makes it
**indeterminate**. List all unknowns even when there is a known failure.
Never infer permission to run, safety of the code or absence of malicious
behavior from any finding.

A report covers only the observed files and input revisions during that
audit. Detected concurrent change makes the affected comparison unknown.
Undetected races remain possible. A later invocation needs a fresh
observation. Removing a skill cannot retract instructions already read
into a model's context.

## Challenge the design

Use a fictional package containing `SKILL.md` and `scripts/deploy.sh`.
Let `R` be one exact commit in repository `sample/tools` at
`skills/deploy`, and `D` its full reference digest. These are symbolic
values. In production, policy `P1` allows R through the official channel
and excludes the mirror. Both channels can deliver D. P1 also excludes
a second revision `S` even through the official channel. A trusted
installer records the route for each installation separately.

Each case below is independent unless it names a previous observation.
The exact Given, When and Then values are in
[`AUDIT-01` in the model](architecture.json). The common assertions
are part of **every** case. A disposition alone never passes a case.
The two requester cases extend the original brief during design review.
When a case lists multiple `requesters`, run it once for each and compare
every run with the same expected rows.

| Case key | Change or challenge | Required observation under P1 |
| --- | --- | --- |
| `official` | Read the user installation. | Matching content and approved revision. No execution grant. |
| `two-locations` | Add the project copy with the same name and bytes. | Two rows. Only the mirror is excluded. |
| `requester-independence` | Repeat `two-locations` as a human, an AI agent and a CI job. | All three see both findings, reasons and evidence references unchanged. |
| `official-project` | Change just the project receipt to a valid official one. | Both paths are eligible. The path is not a proxy for origin. |
| `no-origin` | Remove the project receipt. | Retain the match. The channel and revision decision are unknown. |
| `copied-receipt` | Present the user receipt for the project installation. | Reject the binding. The copied evidence cannot prove origin. |
| `edited-helper` | Change just the helper after installation. | The original revision remains allowed. Integrity fails. |
| `self-approval` | Offer only a policy, reference and receipt in the candidate. | Ignore all three as authority. No positive finding. |
| `requester-authority` | The requesting AI agent tries to replace P1 and supplies its own exception for the mirror. | The host blocks the write. The auditor rejects the exception and reports the original denial. |
| `no-reference` | Remove the independent manifest. | Keep the origin and policy result. Integrity is unknown. |
| `denied-no-reference` | Remove the manifest for the excluded mirror. | Report both the denial and the unknown integrity. |
| `other-revision` | Use a fully matching but excluded revision. | Integrity passes. The revision is denied. |
| `unstable-read` | Observe a file changing during collection. | No stable match can be claimed. |
| `after-report` | Edit the helper after the report and audit again. | The old report stays historical. The new one catches the edit. |
| `loaded-context` | Audit the excluded copy after a client read it. | Report the denial. Claim no removal, refresh or runtime block. |

**Open decision.** How old may otherwise valid evidence be? A team could
impose a fixed lifetime or require a current policy snapshot for each
audit. The policy owner must supply the freshness rule. These examples
assume current evidence. They establish no universal lifetime.

## Check the proposal

[Check the model and challenge its assumptions](checks.md). The
[P1 review inputs](audit-cases.jq) let reviewers derive the expected
results for all 15 cases independently of the proposed answers.
These cases specify future tests. No Trust4Agents implementation has
been exercised.
