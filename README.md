# PostgreSQL for AMD64 and ARM64

[README](README.md) | [中文文档](README_zh.md)

[Release 18.7](https://github.com/HuChengSheng/docker-postgresql/releases/tag/18.7) · [Release checklist](maintenance/RELEASE.md)

The published `18.7` image predates the additional volume and upgrade guards, checksum handling and multi-word argument fixes in [PR #5](https://github.com/HuChengSheng/docker-postgresql/pull/5). These changes are on the [18 branch](https://github.com/HuChengSheng/docker-postgresql/tree/18) for a subsequent verified patch.

Run PostgreSQL 18.7 on Ubuntu 24.04 with a persistent data volume and streaming replication. Docker selects the matching Linux image for an AMD64 or ARM64 host. Mount your volume at `/var/lib/postgresql` to keep the cluster when you recreate the container.

```sh
docker pull huchengsheng/postgresql:18.7
# Or pull the same image from GitHub Container Registry
docker pull ghcr.io/huchengsheng/postgresql:18.7
```

[Quick start](#quickstart) · [18.7 release notes](https://github.com/HuChengSheng/docker-postgresql/releases/tag/18.7) · [Docker Hub](https://hub.docker.com/r/huchengsheng/postgresql) · [GitHub Packages](https://github.com/users/HuChengSheng/packages/container/package/postgresql)

## Use with GitLab

[GitLab 19.x supports PostgreSQL 17 and 18](https://docs.gitlab.com/install/requirements/#postgresql). The [GitLab Compose stack](https://github.com/HuChengSheng/docker-gitlab/blob/master/docker-compose.yml) pairs `huchengsheng/postgresql:18.7` with [Redis 7.4.12](https://github.com/HuChengSheng/docker-redis/tree/7.4). Use a single stack. Starting this repository's standalone Compose file creates a separate database and publishes port `5432` on the host.

The GitLab stack uses `DB_HOST=postgresql`, `DB_PORT=5432`, `DB_USER=gitlab` and `DB_NAME=gitlabhq_production`. Set the same strong `DB_PASS` on both services. On the database service use `DB_EXTENSION=pg_trgm,btree_gist,amcheck` and `max_locks_per_transaction=128`. PostgreSQL includes `plpgsql` by default.

A database grant alone may leave the role unable to create tables. The GitLab Compose file grants this permission through `post_start` (Compose 2.30 or later). For a separate installation, connect to the target database as an administrator, check the names and run the following in `psql`.

```sql
\connect gitlabhq_production
GRANT CREATE ON SCHEMA public TO gitlab;
SELECT has_schema_privilege('gitlab', 'public', 'CREATE');
SELECT extname FROM pg_extension ORDER BY extname;
```

Keep the mount at `/var/lib/postgresql`. Back up and test a restore on a copy before any major upgrade. Never switch the existing volume to a different major by changing the tag alone.

## Contents

- [Introduction](#introduction)
  - [Contributing](#contributing)
  - [Issues](#issues)
- [Getting started](#getting-started)
  - [Installation](#installation)
  - [Quickstart](#quickstart)
  - [Persistence](#persistence)
  - [Trusting local connections](#trusting-local-connections)
  - [Setting `postgres` user password](#setting-postgres-user-password)
  - [Creating database user](#creating-database-user)
  - [Creating databases](#creating-databases)
  - [Granting user access to a database](#granting-user-access-to-a-database)
  - [Enabling extensions](#enabling-extensions)
  - [Creating replication user](#creating-replication-user)
  - [Setting up a replication cluster](#setting-up-a-replication-cluster)
  - [Creating a snapshot](#creating-a-snapshot)
  - [Creating a backup](#creating-a-backup)
  - [Command-line arguments](#command-line-arguments)
  - [Logs](#logs)
  - [UID/GID mapping](#uidgid-mapping)
- [Maintenance](#maintenance)
  - [Upgrading](#upgrading)
  - [Shell Access](#shell-access)

# Introduction

`Dockerfile` to create a [Docker](https://www.docker.com/) container image for [PostgreSQL](http://postgresql.org/).

PostgreSQL is an object-relational database management system (ORDBMS) with an emphasis on extensibility and standards-compliance [[source](https://en.wikipedia.org/wiki/PostgreSQL)].

## Contributing

If you find this image useful here's how you can help:

- Send a pull request with your awesome features and bug fixes
- Help users resolve their [issues](../../issues?q=is%3Aopen+is%3Aissue).
- Support the development of this image with a [donation](http://www.damagehead.com/donate/)

## Issues

Before reporting your issue please try updating Docker to the latest version and check if it resolves the issue. Refer to the Docker [installation guide](https://docs.docker.com/installation) for instructions.

SELinux users should try disabling SELinux using the command `setenforce 0` to see if it resolves the issue.

If the above recommendations do not help then [report your issue](../../issues/new) along with the following information:

- Output of the `docker version` and `docker info` commands
- The `docker run` command or `docker-compose.yml` used to start the image. Mask out the sensitive bits.
- Please state if you are using [Boot2Docker](http://www.boot2docker.io), [VirtualBox](https://www.virtualbox.org), etc.

# Getting started

## Installation

Published version tags are available from Docker Hub as `huchengsheng/postgresql` and from GitHub Container Registry as `ghcr.io/huchengsheng/postgresql`. Both registries use the same tag for Linux AMD64 and ARM64.

Before tagging, compare the official release with the previous patch, review the Docker integration report, and run both tests on AMD64 and ARM64. Use an isolated Docker daemon with PGDG access. The upgrade test installs the preceding major in a disposable volume. It never needs an existing database volume.

```sh
image=huchengsheng/postgresql:18.7
docker build -t "$image" .
bash scripts/integration.sh "$image"
bash scripts/upgrade.sh "$image"
```

Only push a matching version tag after all checks and restore rehearsals pass. The release workflow uses `DOCKERHUB_TOKEN` to publish to Docker Hub and mirrors the version on GHCR.

Build the PostgreSQL 18.7 image from this checkout.

```bash
docker build -t huchengsheng/postgresql:18.7 .
```

## Quickstart

Start PostgreSQL using:

```bash
docker run --name postgresql -itd --restart always \
  --publish 5432:5432 \
  --volume postgresql:/var/lib/postgresql \
  huchengsheng/postgresql:18.7
```

Login to the PostgreSQL server using:

```bash
docker exec -it postgresql sudo -u postgres psql
```

*Alternatively, you can use the sample [docker-compose.yml](docker-compose.yml) file to start the container using [Docker Compose](https://docs.docker.com/compose/)*

## Persistence

For PostgreSQL to preserve its state across container shutdown and startup you should mount a volume at `/var/lib/postgresql`. If you don't like the default volume destination then you can change it

> *The [Quickstart](#quickstart) command already mounts a volume for persistence.*

SELinux users should update the security context of the host mountpoint so that it plays nicely with Docker:

```bash
mkdir -p /srv/docker/postgresql
chcon -Rt svirt_sandbox_file_t /srv/docker/postgresql
```

## Trusting local connections

By default connections to the PostgreSQL server need to authenticated using a password. If desired you can trust connections from the local network using the `PG_TRUST_LOCALNET` variable.

```bash
docker run --name postgresql -itd --restart always \
  --env 'PG_TRUST_LOCALNET=true' \
  huchengsheng/postgresql:18.7
```

> **Note**
>
> The local network here is network to which the container is attached. This has different meanings depending on the `--net` parameter specified while starting the container. In the default configuration, this parameter would trust connections from other containers on the `docker0` bridge.

## Setting `postgres` user password

By default the `postgres` user is not assigned a password and as a result you can only login to the PostgreSQL server locally. If you wish to login remotely to the PostgreSQL server as the `postgres` user, you will need to assign a password for the user using the `PG_PASSWORD` variable.

```bash
docker run --name postgresql -itd --restart always \
  --env 'PG_PASSWORD=passw0rd' \
  huchengsheng/postgresql:18.7
```


> **Note**
>
> - When [persistence](#persistence) is in use, `PG_PASSWORD` is effective on the first run.
> - This feature is only available in the `latest` and versions > `9.4-10`

## Creating database user

A new PostgreSQL database user can be created by specifying the `DB_USER` and `DB_PASS` variables while starting the container.

```bash
docker run --name postgresql -itd --restart always \
  --env 'DB_USER=dbuser' --env 'DB_PASS=dbuserpass' \
  huchengsheng/postgresql:18.7
```

> **Notes**
>
> - The created user can login remotely
> - The container will error out if a password is not specified for the user
> - No changes will be made if the user already exists
> - Only a single user can be created at each launch

## Creating databases

A new PostgreSQL database can be created by specifying the `DB_NAME` variable while starting the container.

```bash
docker run --name postgresql -itd --restart always \
  --env 'DB_NAME=dbname' \
  huchengsheng/postgresql:18.7
```

By default databases are created by copying the standard system database named `template1`. You can specify a different template for your database using the `DB_TEMPLATE` parameter. Refer to [Template Databases](https://www.postgresql.org/docs/18/manage-ag-templatedbs.html) for further information.

Additionally, more than one database can be created by specifying a comma separated list of database names in `DB_NAME`. For example, the following command creates two new databases named `dbname1` and `dbname2`.

*This feature is only available in releases greater than `9.1-1`*

```bash
docker run --name postgresql -itd --restart always \
  --env 'DB_NAME=dbname1,dbname2' \
  huchengsheng/postgresql:18.7
```

## Granting user access to a database

If the `DB_USER` and `DB_PASS` variables are specified along with the `DB_NAME` variable, then the user specified in `DB_USER` will be granted access to all the databases listed in `DB_NAME`. Note that if the user and/or databases do not exist, they will be created.

```bash
docker run --name postgresql -itd --restart always \
  --env 'DB_USER=dbuser' --env 'DB_PASS=dbuserpass' \
  --env 'DB_NAME=dbname1,dbname2' \
  huchengsheng/postgresql:18.7
```

In the above example `dbuser` with be granted access to both the `dbname1` and `dbname2` databases.

# Enabling extensions

The image also packages the [postgres contrib module](https://www.postgresql.org/docs/18/contrib.html). A comma separated list of modules can be specified using the `DB_EXTENSION` parameter.

```bash
docker run --name postgresql -itd \
  --env 'DB_NAME=db1,db2' --env 'DB_EXTENSION=unaccent,pg_trgm' \
  huchengsheng/postgresql:18.7
```

The above command enables the `unaccent` and `pg_trgm` modules on the databases listed in `DB_NAME`, namely `db1` and `db2`.

> **NOTE**:
>
> This option deprecates the `DB_UNACCENT` parameter.

## Creating replication user

Similar to the creation of a database user, a new PostgreSQL replication user can be created by specifying the `REPLICATION_USER` and `REPLICATION_PASS` variables while starting the container.

```bash
docker run --name postgresql -itd --restart always \
  --env 'REPLICATION_USER=repluser' --env 'REPLICATION_PASS=repluserpass' \
  huchengsheng/postgresql:18.7
```

> **Notes**
>
> - The created user can login remotely
> - The container will error out if a password is not specified for the user
> - No changes will be made if the user already exists
> - Only a single user can be created at each launch

*It is a good idea to create a replication user even if you are not going to use it as it will allow you to setup slave nodes and/or generate snapshots and backups when the need arises.*

## Setting up a replication cluster

When the container is started, it is by default configured to act as a master node in a replication cluster. This means that you can scale your PostgreSQL database backend when the need arises without incurring any downtime. However do note that a replication user must exist on the master node for this to work.

Begin by creating the master node of our cluster:

```bash
docker run --name postgresql-master -itd --restart always \
  --env 'DB_USER=dbuser' --env 'DB_PASS=dbuserpass' --env 'DB_NAME=dbname' \
  --env 'REPLICATION_USER=repluser' --env 'REPLICATION_PASS=repluserpass' \
  huchengsheng/postgresql:18.7
```

Notice that no additional arguments are specified while starting the master node of the cluster.

To create a replication slave the `REPLICATION_MODE` variable should be set to `slave` and additionally the `REPLICATION_HOST`, `REPLICATION_PORT`, `REPLICATION_SSLMODE`, `REPLICATION_USER` and `REPLICATION_PASS` variables should be specified.

Create a slave node:

```bash
docker run --name postgresql-slave01 -itd --restart always \
  --link postgresql-master:master \
  --env 'REPLICATION_MODE=slave' --env 'REPLICATION_SSLMODE=prefer' \
  --env 'REPLICATION_HOST=master' --env 'REPLICATION_PORT=5432'  \
  --env 'REPLICATION_USER=repluser' --env 'REPLICATION_PASS=repluserpass' \
  huchengsheng/postgresql:18.7
```

*In the above command, we used docker links so that we can address the master node using the `master` alias in `REPLICATION_HOST`.*

> **Note**
>
> - The default value of `REPLICATION_PORT` is `5432`
> - The default value of `REPLICATION_SSLMODE` is `prefer`
> - The value of `REPLICATION_USER` and `REPLICATION_PASS` should be the same as the ones specified on the master node.
> - With [persistence](#persistence) in use, if the container is stopped and started, for the container continue to function as a slave you need to ensure that `REPLICATION_MODE=slave` is defined in the containers environment. In the absense of which the slave configuration will be turned off and the node will allow writing to it while having the last synced data from the master.

And just like that with minimal effort you have a PostgreSQL replication cluster setup. You can create additional slaves to scale the cluster horizontally.

Here are some important notes about a PostgreSQL replication cluster:

 - Writes can only occur on the master
 - Slaves are read-only
 - For best performance, limit the reads to the slave nodes

## Creating a snapshot

Similar to a creating replication slave node, you can create a snapshot of the master by specifying `REPLICATION_MODE=snapshot`.

Once the master node is created as specified in [Setting up a replication cluster](#setting-up-a-replication-cluster), you can create a snapshot using:

```bash
docker run --name postgresql-snapshot -itd --restart always \
  --link postgresql-master:master \
  --env 'REPLICATION_MODE=snapshot' --env 'REPLICATION_SSLMODE=prefer' \
  --env 'REPLICATION_HOST=master' --env 'REPLICATION_PORT=5432'  \
  --env 'REPLICATION_USER=repluser' --env 'REPLICATION_PASS=repluserpass' \
  huchengsheng/postgresql:18.7
```

The difference between a slave and a snapshot is that a slave is read-only and updated whenever the master data is updated (streaming replication), while a snapshot is read-write and is not updated after the initial snapshot of the data from the master.

This is useful for developers to quickly snapshot the current state of a live database and use it for development/debugging purposes without altering the database on the live instance.

## Creating a backup

Just as the case of setting up a slave node or generating a snapshot, you can also create a backup of the data on the master by specifying `REPLICATION_MODE=backup`.

> The backups are generated with [pg_basebackup](https://www.postgresql.org/docs/18/app-pgbasebackup.html) using the replication protocol.

Once the master node is created as specified in [Setting up a replication cluster](#setting-up-a-replication-cluster), you can create a point-in-time backup using:

```bash
docker run --name postgresql-backup -it --rm \
  --link postgresql-master:master \
  --env 'REPLICATION_MODE=backup' --env 'REPLICATION_SSLMODE=prefer' \
  --env 'REPLICATION_HOST=master' --env 'REPLICATION_PORT=5432'  \
  --env 'REPLICATION_USER=repluser' --env 'REPLICATION_PASS=repluserpass' \
  --volume /srv/docker/backups/postgresql.$(date +%Y%m%d%H%M%S):/var/lib/postgresql \
  huchengsheng/postgresql:18.7
```

Once the backup is generated, the container will exit and the backup of the master data will be available at `/srv/docker/backups/postgresql.XXXXXXXXXXXX/`. Restoring the backup involves starting a container with the data in `/srv/docker/backups/postgresql.XXXXXXXXXXXX`.

## Command-line arguments

Pass each server option as a separate argument. Quote values containing spaces, for example `-c "cluster_name=maintenance test"`. With no command, the optional `EXTRA_ARGS` environment variable accepts whitespace-separated options such as `-c log_connections=on`. It defaults to empty and does not interpret shell quotes.

You can customize the launch command of PostgreSQL server by specifying arguments for `postgres` on the `docker run` command. For example the following command enables connection logging:

```bash
docker run --name postgresql -itd --restart always \
  huchengsheng/postgresql:18.7 -c log_connections=on
```

Please refer to the documentation of [postgres](https://www.postgresql.org/docs/18/app-postgres.html) for the complete list of available options.

## Logs

By default the PostgreSQL server logs are sent to the standard output. Using the [Command-line arguments](#command-line-arguments) feature you can configure the PostgreSQL server to send the log output to a file using the `-c logging_collector=on` argument:

```bash
docker run --name postgresql -itd --restart always \
  huchengsheng/postgresql:18.7 -c logging_collector=on
```

To access the PostgreSQL logs you can use `docker exec`. For example:

```bash
docker exec -it postgresql tail -f /var/log/postgresql/postgresql-18-main.log
```

# UID/GID mapping

The files and processes created by the container are owned by the `postgres` user that is internal to the container. In the absense of user namespace in docker the UID and GID of the containers `postgres` user may have different meaning on the host.

For example, a user on the host with the same UID and/or GID as the `postgres` user of the container will be able to access the data in the persistent volumes mounted from the host as well as be able to KILL the `postgres` server process started by the container.

To circumvent this issue you can specify the UID and GID for the `postgres` user of the container using the `USERMAP_UID` and `USERMAP_GID` variables respectively.

For example, if you want to assign the `postgres` user of the container the UID and GID `999`:

```bash
docker run --name postgresql -itd --restart always \
  --env 'USERMAP_UID=999' --env 'USERMAP_GID=999' \
  huchengsheng/postgresql:18.7
```

# Maintenance

## Upgrading

Keep `composite_type_mismatch=error`. The other modes weaken checks for incompatible composite values. Review the [release notes](https://www.postgresql.org/docs/18/release-18-7.html) for affected indexes and C extensions before resuming writes.

Mount the **parent** volume at `/var/lib/postgresql`. A patch update reuses `18/main`. A missing target with an older cluster can start `pg_upgrade`. Stop all writers, verify a backup by restoring it separately, and rehearse major upgrades on a copy. The entrypoint installs the old PGDG server and client and matches the old checksum setting. Provide compatible extensions for both versions. Review custom configuration and authentication rules separately. Never copy old configuration files over the new defaults wholesale.

If startup reports an unexpected version, an incomplete directory or `18.upgrade-in-progress`, stop retries. Preserve both directories and logs, check the mount and restore the verified backup to a clean volume before retrying. Never delete the marker to force startup.

Review the [18.7 migration notes](https://www.postgresql.org/docs/18/release-18-7.html) for affected indexes requiring `REINDEX` and guidance on rebuilding C extensions. Start a new full backup after updating. Older incremental backups may be corrupt.

For a same-major patch only, follow these steps.

  1. Build the updated Docker image:

  ```bash
  docker build -t huchengsheng/postgresql:18.7 .
  ```

  2. Stop the currently running image:

  ```bash
  docker stop postgresql
  ```

  3. Remove the stopped container

  ```bash
  docker rm postgresql
  ```

  4. Start the updated image with the same volume and port, and reapply your original environment settings. For the Quickstart volume:

  ```bash
  docker run --name postgresql -itd \
    --volume postgresql:/var/lib/postgresql --publish 5432:5432 \
    huchengsheng/postgresql:18.7
  ```

## Shell Access

For debugging and maintenance purposes you may want access the containers shell. If you are using Docker version `1.3.0` or higher you can access a running containers shell by starting `bash` using `docker exec`:

```bash
docker exec -it postgresql bash
```

## Test a local build

Use a disposable Docker host with network access to PGDG. The tests provision isolated volumes and reinstall the preceding major for the migration rehearsal. Run on both Linux AMD64 and ARM64.

```sh
docker build -t local/postgresql:18.7 .
bash scripts/test-volume.sh
bash scripts/integration.sh local/postgresql:18.7
bash scripts/upgrade.sh local/postgresql:18.7
```

The integration test checks TLS, authentication, restart, streaming replay, a snapshot and a physical restore. The migration test checks the interrupted-upgrade guard, a row, an extension and the checksum setting. Test production extensions and tablespaces on a separate restored copy.
