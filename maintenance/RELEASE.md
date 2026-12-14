# Releasing PostgreSQL

[Supported versions](https://www.postgresql.org/support/versioning/) · [Release notes](https://www.postgresql.org/docs/release/) · [Upgrading](https://www.postgresql.org/docs/current/upgrading.html) · [Ubuntu packages](https://www.postgresql.org/download/linux/ubuntu/)

The scheduled maintainer checks official stable releases and works on each supported major branch independently. GitHub Actions publishes numeric tags only. A documentation commit never requires a new image tag.

## Prepare a candidate

1. Fetch full history and tags. Reconcile existing PRs, releases, both registries and any interrupted run before starting. Use the current series tip. Initialize only a new series from master, then review applicable fixes from supported branches. Retain EOL history and stop updates.
2. Compare the last published release in that series with the new official release. For a new series, compare the most recent stable baseline. Review the source diff, release and security notes, packages, build artifacts, installation, configuration, migrations, dependencies and upgrade path. Record the complete change index and Docker impact, including deliberate non-changes, in English.
3. Review Dockerfile, startup, configuration, permissions, storage, Compose files and deployment examples. Preserve user data and existing options. Update the English README, changelog and Docker Hub guide. Translate the full README into Simplified Chinese in `README_zh.md`. Preserve each section, setting, table, warning and example. Check all translated links, anchors and command blocks against `README.md`. Check ShellCheck, shell syntax, actionlint, Dockerfile, YAML, version, branch, examples and documentation links.
4. Commit the candidate. Build and run its actual AMD64 and ARM64 binaries against isolated volumes. Record native or emulated execution, logs, image or OCI archive digests and backup IDs. Test cluster ownership, missing or mismatched PG_VERSION, incomplete upgrades, multi-word options and checksum preservation. Run scripts/test-volume.sh, scripts/integration.sh and scripts/upgrade.sh where available. Upgrade real data from the preceding major, check streaming replay after restart, and read back a deleted row after restore.
5. Add only the report and notes described below in a follow-up commit. Run `bash scripts/check-release.sh "$(cat VERSION)"` with Bash, jq, GNU coreutils and full tags. Review the evidence and diff. A JSON result cannot replace a real test.

## Evidence for each version

Use the numeric branch as `SERIES` and the full official number as `VERSION`.

- `maintenance/reports/SERIES/VERSION.md` contains official links, prior version, upstream diff, risks, compatibility, configuration and migration decisions, test details and sanitized evidence for both platforms. Link the PR and expected release URLs. Record final verification on the PR.
- `maintenance/reports/SERIES/VERSION.json` records `version`, `previous` (the prior numeric tag or an empty string for a new series), `tested_commit` (full Git SHA), `upstream_diff` and `static` (both must equal `pass`). The `platforms` object must have separate `amd64` and `arm64` objects. Each includes `mode` (`native` or `qemu`), `digest` (`sha256:` plus 64 lowercase hex characters), and a separate `pass` result for each field below.

  `build`, `startup`, `version`, `persistence`, `restart`, `backup`, `restore`, `pg_isready`, `initialization`, `users`, `databases`, `extensions`, `tls`, `replication`, `pg_upgrade`, `checksums`, `volume_guards`, `arguments`

- `maintenance/releases/VERSION.md` contains the English release summary, changes, compatibility and upgrade notes. On the first patch after a baseline below, explain the fixes and include the linked PR. The renderer adds pull commands, verified digest and deployment links.

## Required fixes

[The baseline list](required-fixes.txt) records the series, historical tag, required merge and PR number. Check the commit is an ancestor and verify the behavior still works. These fixes first ship in a later verified release of the same supported series.

- After 18.7 on `18`, include [PR #5](https://github.com/HuChengSheng/docker-postgresql/pull/5) and verify merge `6e5ff1ae4a7b6f29bc702db1e30f12c61ba582a4`.

## Merge and publish

Open one English PR per series. Verify its base and tested head immediately before merging. Check the merge tree equals the reviewed tree. Rerun the release check, then push the unused exact numeric tag at that merge. Never move an existing tag. Verify the Actions run, both Linux platforms, identical Docker Hub and GHCR indexes, and the GitHub Release digest. Record a fix as shipped only after those checks pass.

Keep incomplete work in a draft. Preserve the logs and retry a code fix at most three times per candidate. After three unsuccessful repairs, open or update an English issue with the failure, attempts and next steps. Report infrastructure and permission blockers separately. Resume a partial release without republishing a verified tag.
