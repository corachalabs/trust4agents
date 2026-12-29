# Contributing to Trust4Agents

Start with a [public issue](https://github.com/corachalabs/trust4agents/issues).
Use synthetic examples and keep credentials, real policies and private paths
out of reports. Agree on scope with the maintainers before starting a change.
Use a branch and link the issue from your pull request. Include what you tested
and any limitations.

## Development environment

We chose Rust for a single native executable with no language runtime to
install on the audit host. The standard library covers the current argument
handling, including Unix arguments that are not valid UTF-8. Building from
source requires a Rust toolchain and a native linker.

We support development on Ubuntu 26.04 (x64 and ARM64) and macOS 26 (ARM64).
Use Rust and Cargo 1.101.0 with rustfmt and Clippy, GNU Make, a POSIX shell
and the standard command-line utilities.
Use a C build toolchain on Linux or the Xcode Command Line Tools on macOS.
The version in [rust-toolchain.toml](rust-toolchain.toml) applies automatically
with rustup. A standalone toolchain of the same version on `PATH` also works.

## Check a clean checkout

Run setup in each checkout. It checks the toolchain and prepares dependencies
from [Cargo.lock](Cargo.lock). This revision has no third-party crates.
With the tools installed, `CARGO_NET_OFFLINE=true make setup` also works.
Keep the default `target/` directory local to each worktree.

| Task | Direct command | Optional mise task |
| --- | --- | --- |
| Prepare the checkout | `make setup` | `mise run setup` |
| Format Rust files in place | `make format` | `mise run format` |
| Check formatting and Clippy | `make lint` | `mise run lint` |
| Run CLI tests | `make test` | `mise run test` |
| Install and test the release build in a temporary prefix | `make smoke` | `mise run smoke` |
| Run lint, tests and the installation check | `make check` | `mise run check` |

Review [mise.toml](mise.toml) before trusting it. Its tasks call the same
[Makefile](Makefile) and prioritize the pinned tools on the project path.
If a system compiler shadows rustup, put the rustup proxies first on
`PATH` and rerun setup.

[CI](.github/workflows/check.yml) runs `make setup` and `make check` on
native runners for all three development targets. The [smoke test](tests/install.sh)
invokes the installed binary by absolute path in a directory with spaces
and compares the working directory and temporary home after the run.
These checks do not publish packages or install hooks.

## Read the CI result

The [gate](.github/ci/) reads GitHub job metadata and annotations for the
same commit, workflow run and attempt. Failures, manual cancellations,
missing jobs and ambiguous evidence always block the gate.

| Trigger | Check | Required coverage |
| --- | --- | --- |
| Pull request or push to `main` | `ci-gate` | Both Ubuntu jobs and macOS, with the capacity exception below |
| Tag push or manual run, including on `main` | `release-gate` | All three native jobs must pass |

Only `ci-gate` can pass with an **incomplete validation** warning. GitHub
must have cancelled macOS before assigning a runner or executing any steps
and reported both the allocation error and the macOS ARM64 capacity notice.
On pull requests and pushes to `main`, the macOS job uses job-level
`continue-on-error`. Read `ci-gate` for the integration result. It checks the
individual steps even if GitHub reports success for the job. A failed test
still blocks integration. Rerun the full workflow to complete coverage in
one attempt. Tags and manual runs keep all three jobs strict.

## Verify a release candidate

Push the candidate tag or run **Check Trust4Agents** manually on the candidate
ref. Verify that the run used the exact commit intended for publication.
Record the successful `release-gate` run and attempt alongside the candidate.
If the commit changes, repeat verification. A passing `ci-gate` alone cannot
qualify a release. Publication requires a separate decision.

Run `bash .github/ci/test-gate.sh` with Bash and jq to test the policy offline.
The live gate also uses the GitHub CLI. Building and running `t4a` requires
neither jq nor the GitHub CLI.

## Optional local hooks

[Lefthook](lefthook.yml) checks staged whitespace before a commit and runs
`make check` before a push. If you already manage hooks, review them first.
Git worktrees can share hooks. With Lefthook on your path, opt in with
`lefthook install` and remove its hooks with `lefthook uninstall`.
