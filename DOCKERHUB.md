# PostgreSQL 18.7

`huchengsheng/postgresql:18.7` runs PostgreSQL on Ubuntu 24.04. The same tag supports Linux on x86-64 (`linux/amd64`) and ARM64 (`linux/arm64`). Docker selects the image for your platform.

GitLab 19.x supports PostgreSQL 17 and 18. The [GitLab Compose file](https://github.com/HuChengSheng/docker-gitlab/blob/master/docker-compose.yml) pairs PostgreSQL 18.7 with Redis 7.4.12. Check the [GitLab settings](https://github.com/HuChengSheng/docker-postgresql/tree/master#use-with-gitlab) for required extensions and schema privileges. Keep the database port private.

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

The project README also includes examples for streaming replication, snapshots, and backups. [Source and configuration guide](https://github.com/HuChengSheng/docker-postgresql)
