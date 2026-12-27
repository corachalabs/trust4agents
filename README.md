# Trust4Agents

Two installations of a skill called `deploy` contain the same files.
One came through an approved release channel. The other arrived through
a mirror the team has excluded. What can a developer establish offline
before choosing either copy?

Trust4Agents is a proposed CLI for read-only local audits of agent skills.
The [architecture and acceptance cases](docs/local-audit/README.md)
walk through that decision, including what happens when the source
record is missing. There is no executable yet.

## License and responsibility

The original design materials are licensed under the
[GNU Affero General Public License, version 3 only](LICENSE)
(`AGPL-3.0-only`). Third-party materials retain their own licenses.

**You are responsible for the actions you authorize agents and automation
to take.** A passing preflight cannot grant a deployment permission.
Limit access, review the intended action, keep recoverable backups and
verify the result before relying on automation in a critical environment.

These materials are provided as is, without warranty to the extent
permitted by applicable law. See [sections 15–17](LICENSE#L587-L619).
