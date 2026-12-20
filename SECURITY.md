# Security policy for docker-postgresql

[Report a vulnerability privately](https://github.com/HuChengSheng/docker-postgresql/security/advisories/new) through GitHub. Reports in English or Simplified Chinese are welcome. Reserve public issues and pull requests for non-sensitive bugs and improvements.

## Versions and scope

Use the latest published patch on a [supported PostgreSQL major](https://www.postgresql.org/support/versioning/). The image branches cover PostgreSQL 15 through 19. Include both versions for upgrade issues. Check the [published releases](https://github.com/HuChengSheng/docker-postgresql/releases) for image tags and digests. A commit on a development branch can precede the release containing its fix.

This project handles reports about the container build, role and database initialization, authentication configuration, replication, volume handling and upgrades. For problems in PostgreSQL itself, follow the [upstream security process](https://www.postgresql.org/support/security/). If the affected component is unclear, start with a private report here.

## What to include

- The image registry, exact tag or digest, CPU architecture, Docker and Compose versions.
- The deployment mode, affected feature, prerequisites, expected behavior and observed impact.
- Minimal steps from an isolated test installation using synthetic data, plus relevant redacted logs or configuration.
- Any workaround you have tested and whether the issue persists after a restart or upgrade.

Remove connection strings, database dumps, replication credentials, private keys and customer records before sharing evidence. Revoke any exposed credential at its provider and replace it wherever it was used.

## Coordinated disclosure

Keep technical details in the private advisory while the report is assessed. Maintainers can request clarification there and coordinate a fix and disclosure with the reporter. Check release notes for the fixed image digest and migration instructions. Test recovery on a copy before upgrading a deployment with persistent data.
