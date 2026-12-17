# PostgreSQL on Linux AMD64 and ARM64

[Source code](https://github.com/HuChengSheng/docker-postgresql) · [English guide](https://github.com/HuChengSheng/docker-postgresql/blob/master/README.md) · [简体中文](https://github.com/HuChengSheng/docker-postgresql/blob/master/README_zh.md) · [Releases](https://github.com/HuChengSheng/docker-postgresql/releases)

Run a PostgreSQL server with a persistent cluster, create application roles and databases at startup, and use the same image for a streaming standby or a physical backup. The examples use the environment variables and volume layout of this image.

## Choose a version

Published multi-platform tags include [15.20](https://github.com/HuChengSheng/docker-postgresql/releases/tag/15.20), [16.16](https://github.com/HuChengSheng/docker-postgresql/releases/tag/16.16), [17.12](https://github.com/HuChengSheng/docker-postgresql/releases/tag/17.12), [18.7](https://github.com/HuChengSheng/docker-postgresql/releases/tag/18.7) and [19.0](https://github.com/HuChengSheng/docker-postgresql/releases/tag/19.0). Pin a patch tag that your application supports. The companion GitLab 19 Compose stack uses **18.7**.

The published 18.7 image predates the argument handling, data directory checks and checksum fixes in [PR #5](https://github.com/HuChengSheng/docker-postgresql/pull/5). These changes are on the 18 branch only. Test upgrades on a restored copy first.

```sh
docker pull huchengsheng/postgresql:18.7
```

## Start a local server

These commands use a fresh named volume. The server is accessible through Docker's internal network and the local socket inside the container. Run the SQL command once the logs say the server is ready.

```sh
docker run -d --name pg18 --restart unless-stopped -v pg18-data:/var/lib/postgresql huchengsheng/postgresql:18.7
docker logs --tail 30 pg18
docker exec pg18 psql -U postgres -Atc "SHOW server_version"
```

Open an interactive session with `docker exec -it pg18 psql -U postgres`. Use `\l` to list databases and `\q` to exit. The cluster is stored at `/var/lib/postgresql/18/main`. Reuse the same volume at **/var/lib/postgresql** when recreating the container.

## Create an application database with Compose

This independent example uses a different volume. Save the following as `compose.yaml` in an empty directory. Set `APP_DB_PASSWORD` in a private `.env` file before starting. A random hexadecimal value from `openssl rand -hex 32` works for this example.

```yaml
services:
  db:
    image: huchengsheng/postgresql:18.7
    restart: unless-stopped
    environment:
      DB_NAME: appdb
      DB_USER: appuser
      DB_PASS: ${APP_DB_PASSWORD:?Set APP_DB_PASSWORD}
      DB_EXTENSION: pg_trgm,btree_gist
    volumes:
      - db-data:/var/lib/postgresql
    ports:
      - "127.0.0.1:5432:5432"
volumes:
  db-data:
```

```sh
docker compose up -d
docker compose logs --tail 30 db
docker compose exec db psql -U postgres -d appdb -c "\dx"
docker compose exec db psql -U postgres -d appdb -c "GRANT CREATE ON SCHEMA public TO appuser"
docker compose exec db psql -U appuser -d appdb -c "SELECT current_user, current_database()"
```

Grant schema creation only to roles that run migrations or create tables. The final query should return `appuser` and `appdb`. From another Compose service use `db:5432`. From the host run `psql -h 127.0.0.1 -U appuser -d appdb -W` and enter the password. Omit `ports` when all clients share the Compose network.

## Startup configuration

| Setting | Behavior |
| --- | --- |
| `DB_NAME` | Creates missing databases. Separate multiple names with commas. |
| `DB_USER`, `DB_PASS` | Creates a login role with `CREATEDB` and grants database privileges. For a restricted role, create it manually in SQL. |
| `DB_TEMPLATE` | Selects the template for a new database. Defaults to `template1`. |
| `DB_EXTENSION` | Enables installed extensions in each listed database. Check availability in `pg_available_extensions`. |
| `PG_PASSWORD` | Sets the superuser password on first initialization. Use `\password` in psql to change an existing password. |
| `PG_SSL` | Supply `server.crt` and `server.key` in `/etc/postgresql/certs`. The image enables TLS automatically when both exist. |
| `PG_TRUST_LOCALNET` | Defaults to `false`. Setting it to `true` allows passwordless access from the local network. |

Pass server options through Compose, for example `command: ["-c", "max_locks_per_transaction=128"]`. Changes to `DB_PASS` do not rotate passwords on existing roles.

## Replication and physical backups

1. Configure the primary with `REPLICATION_USER` and `REPLICATION_PASS`. Keep the replication password separate from application credentials.
2. On the same private network, start a second container with the **same PostgreSQL major version**, its own empty volume, the same replication credentials, `REPLICATION_HOST=db`, `REPLICATION_PORT=5432` and `REPLICATION_MODE=slave`. Set `REPLICATION_SSLMODE` to match the primary's TLS configuration.
3. Check `SELECT pg_is_in_recovery();` on the standby. It should return `t`. Check `SELECT application_name, state FROM pg_stat_replication;` on the primary for a streaming connection.

For a writable point-in-time copy, select `snapshot` on a new volume. Select `backup` to take a physical base backup and exit. A standby follows changes on the primary, including accidental deletions. Keep separate backup copies. [Streaming replication](https://www.postgresql.org/docs/18/warm-standby.html) · [Base backups](https://www.postgresql.org/docs/18/app-pgbasebackup.html)

## Back up and test a restore

Run these commands against the Compose example. They create a custom-format archive, copy it to the host and restore into a fresh test database. Choose a new file name and database name for subsequent tests.

```sh
docker compose exec -T db pg_dump -U postgres -Fc -f /tmp/appdb.dump appdb
docker compose cp db:/tmp/appdb.dump ./appdb.dump
docker compose exec -T db createdb -U postgres appdb_restore
docker compose exec -T db pg_restore -U postgres --exit-on-error -d appdb_restore /tmp/appdb.dump
docker compose exec -T db psql -U postgres -d appdb_restore -c "\dx"
```

Check application tables and row counts in the restored database. Store the archive off the database host. When moving to another server, also export roles and tablespaces with `pg_dumpall --globals-only` and protect that file as a secret. [Backup and restore](https://www.postgresql.org/docs/18/backup-dump.html)

## Upgrades and troubleshooting

- **Major version change** — Stop writes, back up the whole volume and rehearse on a copy. The entrypoint can install old binaries and run `pg_upgrade` when it finds a previous cluster in the expected layout. This needs package access, compatible extensions and space for another cluster. [Upgrade requirements](https://www.postgresql.org/docs/18/pgupgrade.html)
- **Connection refused** — Check `docker compose ps` and `docker compose logs db`. Verify that the client uses the correct host and port for its network.
- **Permission denied for schema public** — Check schema privileges in the target database with `\dn+`. Database access and schema creation are separate grants.

## GitLab deployment

[GitLab 19.x](https://docs.gitlab.com/install/requirements/#postgresql) supports PostgreSQL 17 and 18. The [GitLab 19.6.4 Compose file](https://github.com/HuChengSheng/docker-gitlab/blob/19.6.4/docker-compose.yml) pairs `huchengsheng/postgresql:18.7` with `huchengsheng/redis:7.4.12` on a private network. For a separate deployment, use `DB_EXTENSION=pg_trgm,btree_gist,amcheck`, verify `plpgsql` and grant the application role permission to create objects in the public schema. [Connection and privilege checks](https://github.com/HuChengSheng/docker-postgresql/blob/master/README.md#use-with-gitlab)

## Project links

[Dockerfile](https://github.com/HuChengSheng/docker-postgresql/blob/master/Dockerfile) · [Compose example](https://github.com/HuChengSheng/docker-postgresql/blob/master/docker-compose.yml) · [GitHub Packages](https://github.com/HuChengSheng/docker-postgresql/pkgs/container/postgresql) · [PostgreSQL source](https://github.com/postgres/postgres) · [PostgreSQL manuals](https://www.postgresql.org/docs/) · [GitLab integration](https://github.com/HuChengSheng/docker-gitlab)
