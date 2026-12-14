# PostgreSQL 19.0

`huchengsheng/postgresql:19.0` runs PostgreSQL on Ubuntu 24.04. Docker selects Linux AMD64 or ARM64. [Release notes](https://github.com/HuChengSheng/docker-postgresql/releases/tag/19.0)

GitLab 19.x supports PostgreSQL 17 and 18. The [GitLab Compose file](https://github.com/HuChengSheng/docker-gitlab/blob/master/docker-compose.yml) pairs PostgreSQL 18.7 with Redis 7.4.12. This series is outside the supported range for GitLab 19.x. Keep existing data on its matching major until you have tested a migration.

## Quick start

Run these commands to create a local database, keep its data in a named volume, and open a SQL session inside the container.

```sh
docker run -d --name pg19 -v pg19-data:/var/lib/postgresql huchengsheng/postgresql:19.0
docker exec -it pg19 psql -U postgres
```

Run `SELECT version();` to check the server version and `\q` to exit. When recreating the container, mount the same volume at `/var/lib/postgresql`. The PostgreSQL 19 cluster lives in `19/main` inside that volume.

## Connect an application

To connect from the Docker host, supply `-p 127.0.0.1:5432:5432` when creating the container. Set the following environment variables with `-e` or `--env-file`.

| Variable | Purpose |
| --- | --- |
| `DB_NAME` | Create one database or a comma-separated list of databases. |
| `DB_USER` and `DB_PASS` | Create a login role and grant it access to the databases listed in `DB_NAME`. |
| `DB_EXTENSION` | Enable comma-separated extensions in those databases, for example `unaccent`. |
| `PG_PASSWORD` | Set the password for the `postgres` superuser when initializing a new cluster. |

The project README also includes examples for streaming replication, snapshots, and backups. [Source and configuration guide](https://github.com/HuChengSheng/docker-postgresql/tree/19)

## Server options

Pass each server option as a separate argument. Quote values containing spaces, for example `-c "cluster_name=maintenance test"`. With no command, the optional `EXTRA_ARGS` environment variable accepts whitespace-separated options such as `-c log_connections=on`. It defaults to empty and does not interpret shell quotes.

## Upgrade safety

Keep `composite_type_mismatch=error`. The other modes weaken checks for incompatible composite values. Review the [release notes](https://www.postgresql.org/docs/19/release-19.html) for affected indexes and C extensions before resuming writes. Remove `escape_string_warning` and `io_workers` from old server options. Use `io_min_workers` and `io_max_workers` to bound the new worker pool. Only `standard_conforming_strings=on` is supported. Replace RADIUS authentication before upgrading. Review memory use with `max_locks_per_transaction=128` and increased lock wait logging.

Mount the **parent** volume at `/var/lib/postgresql`. A patch update reuses `19/main`. A missing target with an older cluster can start `pg_upgrade`. Stop all writers, verify a backup by restoring it separately, and rehearse major upgrades on a copy. The entrypoint installs the old PGDG server and client and matches the old checksum setting. Provide compatible extensions for both versions. Review custom configuration and authentication rules separately. Never copy old configuration files over the new defaults wholesale.

If startup reports an unexpected version, an incomplete directory or `19.upgrade-in-progress`, stop retries. Preserve both directories and logs, check the mount and restore the verified backup to a clean volume before retrying. Never delete the marker to force startup.

[PostgreSQL 19 migration notes](https://www.postgresql.org/docs/19/release-19.html) cover removed RADIUS support, the retirement of `io_workers` in favor of `io_min_workers`, `io_max_workers`, `io_worker_idle_timeout` and `io_worker_launch_interval`, and warnings for MD5 passwords. Use SCRAM with compatible clients. Review `btree_gist` inet/cidr indexes before upgrading and check whether locale-sensitive `pg_trgm` indexes need rebuilding.
