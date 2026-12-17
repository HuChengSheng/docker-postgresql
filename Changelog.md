# Changelog

## December 13, 2026

The first Linux AMD64 and ARM64 images for these four series preserve multi-word server arguments and check the data directory before upgrading. The reports cover startup, TLS, replication, backup and recovery.

| Image release | Upstream notes | Integration report |
| --- | --- | --- |
| [19.0](https://github.com/HuChengSheng/docker-postgresql/releases/tag/19.0) | [PostgreSQL 19.0](https://www.postgresql.org/docs/19/release-19.html) | [Series 19](https://github.com/HuChengSheng/docker-postgresql/blob/19.0/maintenance/reports/19/19.0.md) |
| [17.12](https://github.com/HuChengSheng/docker-postgresql/releases/tag/17.12) | [PostgreSQL 17.12](https://www.postgresql.org/docs/17/release-17-12.html) | [Series 17](https://github.com/HuChengSheng/docker-postgresql/blob/17.12/maintenance/reports/17/17.12.md) |
| [16.16](https://github.com/HuChengSheng/docker-postgresql/releases/tag/16.16) | [PostgreSQL 16.16](https://www.postgresql.org/docs/16/release-16-16.html) | [Series 16](https://github.com/HuChengSheng/docker-postgresql/blob/16.16/maintenance/reports/16/16.16.md) |
| [15.20](https://github.com/HuChengSheng/docker-postgresql/releases/tag/15.20) | [PostgreSQL 15.20](https://www.postgresql.org/docs/15/release-15-20.html) | [Series 15](https://github.com/HuChengSheng/docker-postgresql/blob/15.20/maintenance/reports/15/15.20.md) |

Stay on the same major for patch upgrades. For a [major upgrade](https://www.postgresql.org/docs/current/upgrading.html), verify extension availability and checksum settings, then rehearse the migration on a restored copy. Keep the original cluster for rollback. Never start an older server against an upgraded directory. GitLab 19 uses PostgreSQL 17 or 18. Keep its existing database major when updating GitLab.

## December 10, 2026

[18.7](https://github.com/HuChengSheng/docker-postgresql/releases/tag/18.7) packages [PostgreSQL 18.7](https://www.postgresql.org/docs/18/release-18-7.html) for both Linux architectures. The [GitLab Compose example](https://github.com/HuChengSheng/docker-gitlab/blob/19.6.4/docker-compose.yml) uses this image and persists the cluster at `/var/lib/postgresql`.

The [18.7 integration review](https://github.com/HuChengSheng/docker-postgresql/blob/18/maintenance/reports/18/18.7.md) covers subsequent branch work. [PR #5](https://github.com/HuChengSheng/docker-postgresql/pull/5) preserves multi-word arguments and checksums and adds safeguards for invalid data directories and interrupted upgrades. The published 18.7 image predates these fixes. Keep a verified backup and inspect the cluster state before retrying an interrupted upgrade.

**9.6**
- postgresql: upgrade to 9.6
- upgrade baseimage to sameersbn/ubuntu:14.04.20170110

**9.5**
- postgresql: upgrade to 9.5

**9.4-17**
- added `DB_EXTENSION` configuration parameter

**9.4-12**
- removed use of single-user mode
- added `DB_TEMPLATE` variable to specify the database template

**9.4-11**
- added `PG_PASSWORD` variable to specify password for `postgres` user

**9.4-9**
- complete rewrite
- `PSQL_TRUST_LOCALNET` config parameter renamed to `PG_TRUST_LOCALNET`
- `PSQL_MODE` config parameter renamed to `REPLICATION_MODE`
- `PSQL_SSLMODE` config parameter renamed to `REPLICATION_SSLMODE`
- defined `/etc/postgresql/certs` as the mountpoint to install SSL key and certificate
- added `PG_SSL` parameter to enable/disable SSL support
- `DB_LOCALE` config parameter renamed to `PG_LOCALE`
- complete rewrite of the README
- add support for creating backups using `pg_basebackup`
- removed `PG_LOCALE` option (doesn't work!)
- added `DEBUG` option to enable bash debugging

**9.4-2**
- added replication options

**9.4-1**
- start: removed `pwfile` logic
- init: added `USERMAP_*` configuration options
- base image update to fix SSL vulnerability

**9.4**
- postgresql: upgrade to 9.4

**9.1-2**
- use the official postgresql apt repo
- feature: automatic data migration on upgrade

**9.1-1**
- upgrade to sameersbn/ubuntu:20141001, fixes shellshock
- support creation of users and databases at launch (`docker run`)
- mount volume at `/var/run/postgresql` allowing the postgresql unix socket to be exposed

**9.1**
- optimized image size by removing `/var/lib/apt/lists/*`.
- update to the sameersbn/ubuntu:12.04.20140818 baseimage
- removed use of supervisord
