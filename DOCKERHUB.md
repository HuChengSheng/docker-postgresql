# PostgreSQL 18.7

`huchengsheng/postgresql:18.7` runs PostgreSQL on Ubuntu 24.04. The same tag supports Linux on x86-64 (`linux/amd64`) and ARM64 (`linux/arm64`). Docker selects the image for your platform.

GitLab 19.x supports PostgreSQL 17 and 18. The [GitLab Compose file](https://github.com/HuChengSheng/docker-gitlab/blob/master/docker-compose.yml) pairs PostgreSQL 18.7 with Redis 7.4.12. Check the [GitLab settings](https://github.com/HuChengSheng/docker-postgresql/tree/18#use-with-gitlab) for required extensions and schema privileges. Keep the database port private.

## Quick start

Run these commands to create a local database, keep its data in a named volume, and open a SQL session inside the container.

```sh
docker run -d --name pg18 -v pg18-data:/var/lib/postgresql huchengsheng/postgresql:18.7
docker exec -it pg18 psql -U postgres
```

Run `SELECT version();` to check the server version and `\q` to exit. When recreating the container, mount the same volume at `/var/lib/postgresql`. The PostgreSQL 18 cluster lives in `18/main` inside that volume.

## Connect an application

To connect from the Docker host, supply `-p 127.0.0.1:5432:5432` when creating the container. Set the following environment variables with `-e` or `--env-file`.

| Variable | Purpose |
| --- | --- |
| `DB_NAME` | Create one database or a comma-separated list of databases. |
| `DB_USER` and `DB_PASS` | Create a login role and grant it access to the databases listed in `DB_NAME`. |
| `DB_EXTENSION` | Enable comma-separated extensions in those databases, for example `unaccent`. |
| `PG_PASSWORD` | Set the password for the `postgres` superuser when initializing a new cluster. |

The project README also includes examples for streaming replication, snapshots, and backups. [Source and configuration guide](https://github.com/HuChengSheng/docker-postgresql/tree/18)

## Server options

Pass each server option as a separate argument. Quote values containing spaces, for example `-c "cluster_name=maintenance test"`. With no command, the optional `EXTRA_ARGS` environment variable accepts whitespace-separated options such as `-c log_connections=on`. It defaults to empty and does not interpret shell quotes.

## Upgrade safety

Keep `composite_type_mismatch=error`. The other modes weaken checks for incompatible composite values. Review the [release notes](https://www.postgresql.org/docs/18/release-18-7.html) for affected indexes and C extensions before resuming writes.

Mount the **parent** volume at `/var/lib/postgresql`. A patch update reuses `18/main`. A missing target with an older cluster can start `pg_upgrade`. Stop all writers, verify a backup by restoring it separately, and rehearse major upgrades on a copy. The entrypoint installs the old PGDG server and client and matches the old checksum setting. Provide compatible extensions for both versions. Review custom configuration and authentication rules separately. Never copy old configuration files over the new defaults wholesale.

If startup reports an unexpected version, an incomplete directory or `18.upgrade-in-progress`, stop retries. Preserve both directories and logs, check the mount and restore the verified backup to a clean volume before retrying. Never delete the marker to force startup.

Review the [18.7 migration notes](https://www.postgresql.org/docs/18/release-18-7.html) for affected indexes requiring `REINDEX` and guidance on rebuilding C extensions. Start a new full backup after updating. Older incremental backups may be corrupt.
