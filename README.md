# Trust4Agents

Two installations of a skill called `deploy` contain the same files.
One came through an approved release channel. The other arrived through
a mirror the team has excluded. What can a developer establish offline
before choosing either copy?

Trust4Agents aims to answer that question with a read-only local audit.
The [architecture and acceptance cases](docs/local-audit/README.md)
explain how the result depends on the evidence available.

**Development preview.** The `t4a` command currently supports help and
version information only. It cannot yet inspect or approve a skill.

## Try the CLI

With Rust 1.101.0, Cargo, rustfmt, Clippy, Make and a native linker on
your path, run these commands from a clean checkout.

```sh
make setup
make check
```

The checks build and install `t4a` in a temporary directory, run the
installed command and remove that installation. To try it yourself in
a separate location, use a fresh prefix.

```sh
prefix=$(mktemp -d)
cargo install --frozen --path . --root "$prefix" --no-track
"$prefix/bin/t4a" --help
"$prefix/bin/t4a" --version
```

Remove the temporary prefix when finished. Both options write to stdout
and exit successfully. Missing, unknown or extra arguments produce a
usage error on stderr and exit with status 2.

See [Contributing](CONTRIBUTING.md) for supported platforms, the toolchain
choice, optional mise tasks and how to run each check.

## License and responsibility

The original software and design materials are licensed under the
[GNU Affero General Public License, version 3 only](LICENSE)
(`AGPL-3.0-only`). Third-party materials retain their own licenses.

**You are responsible for the actions you authorize agents and automation
to take.** A passing preflight cannot grant a deployment permission.
Limit access, review the intended action, keep recoverable backups and
verify the result before relying on automation in a critical environment.

These materials are provided as is, without warranty to the extent
permitted by applicable law. See [sections 15–17](LICENSE#L587-L619).
