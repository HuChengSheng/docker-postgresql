# 适用于 AMD64 和 ARM64 的 PostgreSQL 镜像

[README](README.md) | [中文文档](README_zh.md)

[18.7 发布说明](https://github.com/HuChengSheng/docker-postgresql/releases/tag/18.7) · [发布检查清单](maintenance/RELEASE.md)

已发布的 `18.7` 镜像尚未包含 [PR #5](https://github.com/HuChengSheng/docker-postgresql/pull/5) 中新增的数据卷和升级保护、校验和处理以及带空格参数的修复。这些改动已合入 [18 分支](https://github.com/HuChengSheng/docker-postgresql/tree/18)，将在后续通过验证的补丁版本中发布。

在 Ubuntu 24.04 上运行 PostgreSQL 18.7，支持持久化数据卷和流复制。Docker 会为 AMD64 或 ARM64 主机自动选择对应的 Linux 镜像。将数据卷挂载到 `/var/lib/postgresql`，即可在重建容器时保留原有数据库集群。

```sh
docker pull huchengsheng/postgresql:18.7
# Or pull the same image from GitHub Container Registry
docker pull ghcr.io/huchengsheng/postgresql:18.7
```

[快速开始](#快速开始) · [18.7 发布说明](https://github.com/HuChengSheng/docker-postgresql/releases/tag/18.7) · [Docker Hub](https://hub.docker.com/r/huchengsheng/postgresql) · [GitHub Packages](https://github.com/users/HuChengSheng/packages/container/package/postgresql)

## 接入 GitLab

[GitLab 19.x 支持 PostgreSQL 17 和 18](https://docs.gitlab.com/install/requirements/#postgresql)。[GitLab Compose 配置](https://github.com/HuChengSheng/docker-gitlab/blob/master/docker-compose.yml) 搭配使用 `huchengsheng/postgresql:18.7` 与 [Redis 7.4.12](https://github.com/HuChengSheng/docker-redis/tree/7.4)。一套部署只需启动一次服务。本仓库的独立 Compose 配置会另建数据库，并向宿主机发布 `5432` 端口。

GitLab 部署使用 `DB_HOST=postgresql`、`DB_PORT=5432`、`DB_USER=gitlab` 和 `DB_NAME=gitlabhq_production`。两个服务须设置相同的高强度 `DB_PASS`。数据库服务使用 `DB_EXTENSION=pg_trgm,btree_gist,amcheck` 和 `max_locks_per_transaction=128`。PostgreSQL 默认提供 `plpgsql`。

仅授予数据库权限后，应用角色仍可能无法建表。GitLab Compose 文件通过 `post_start` 授权（需要 Compose 2.30 或更新版本）。单独部署时，请以管理员身份连接目标数据库，核对名称后在 `psql` 中执行下列命令。

```sql
\connect gitlabhq_production
GRANT CREATE ON SCHEMA public TO gitlab;
SELECT has_schema_privilege('gitlab', 'public', 'CREATE');
SELECT extname FROM pg_extension ORDER BY extname;
```

保持挂载点为 `/var/lib/postgresql`。升级主版本前，先备份并在副本上验证恢复。切勿仅修改标签就让其他主版本直接使用现有卷。

## 目录

- [简介](#简介)
  - [参与贡献](#参与贡献)
  - [问题反馈](#问题反馈)
- [入门](#入门)
  - [安装](#安装)
  - [快速开始](#快速开始)
  - [数据持久化](#数据持久化)
  - [信任本地连接](#信任本地连接)
  - [设置 `postgres` 用户密码](#设置-postgres-用户密码)
  - [创建数据库用户](#创建数据库用户)
  - [创建数据库](#创建数据库)
  - [授予用户数据库访问权限](#授予用户数据库访问权限)
  - [启用扩展](#启用扩展)
  - [创建复制用户](#创建复制用户)
  - [搭建复制集群](#搭建复制集群)
  - [创建快照](#创建快照)
  - [创建备份](#创建备份)
  - [命令行参数](#命令行参数)
  - [日志](#日志)
  - [映射 UID 和 GID](#映射-uid-和-gid)
- [维护](#维护)
  - [升级](#升级)
  - [访问容器终端](#访问容器终端)

# 简介

本项目提供用于构建 [Docker](https://www.docker.com/) 版 [PostgreSQL](http://postgresql.org/) 镜像的 `Dockerfile`。

PostgreSQL 是一种对象关系型数据库管理系统（ORDBMS），注重可扩展性和标准兼容性。[[来源](https://en.wikipedia.org/wiki/PostgreSQL)]

## 参与贡献

如果这个镜像对你有帮助，欢迎通过以下方式参与项目。

- 提交拉取请求，添加功能或修复缺陷。
- 协助用户解决[问题](../../issues?q=is%3Aopen+is%3Aissue)。
- 通过[捐赠](http://www.damagehead.com/donate/)支持镜像开发。

## 问题反馈

报告问题前，请先尝试升级到最新版本的 Docker，确认问题是否已解决。具体步骤见 Docker [安装指南](https://docs.docker.com/installation)。

如果使用 SELinux，可在隔离测试环境中用 `setenforce 0` 临时切换到宽容模式，检查问题是否与策略有关。排查后请恢复原有模式。

如果以上方法无效，请[提交问题](../../issues/new)，并提供以下信息。

- `docker version` 和 `docker info` 的输出。
- 启动镜像时使用的 `docker run` 命令或 `docker-compose.yml` 文件。请先隐藏敏感信息。
- 是否使用了 [Boot2Docker](http://www.boot2docker.io)、[VirtualBox](https://www.virtualbox.org) 等工具。

# 入门

## 安装

可从 Docker Hub 拉取 `huchengsheng/postgresql`，也可从 GitHub Container Registry 拉取 `ghcr.io/huchengsheng/postgresql`。两个仓库都为 Linux AMD64 和 ARM64 提供相同的版本标签。

打标签前，比较官方新版本与前一个补丁的差异，审阅 Docker 集成报告，然后分别在 AMD64 和 ARM64 上运行以下两项测试。使用能访问 PGDG 的隔离 Docker 守护进程。升级测试会在临时卷内安装上一个主版本，无需使用现有数据库卷。

```sh
image=huchengsheng/postgresql:18.7
docker build -t "$image" .
bash scripts/integration.sh "$image"
bash scripts/upgrade.sh "$image"
```

所有检查和恢复演练都通过后，才能推送对应的版本标签。发布工作流使用 `DOCKERHUB_TOKEN` 将镜像推送到 Docker Hub，并将同一版本发布到 GHCR。

使用当前检出的源码构建 PostgreSQL 18.7 镜像。

```bash
docker build -t huchengsheng/postgresql:18.7 .
```

## 快速开始

运行以下命令启动 PostgreSQL。

```bash
docker run --name postgresql -itd --restart always \
  --publish 5432:5432 \
  --volume postgresql:/var/lib/postgresql \
  huchengsheng/postgresql:18.7
```

运行以下命令登录 PostgreSQL 服务器。

```bash
docker exec -it postgresql sudo -u postgres psql
```

*也可使用示例 [docker-compose.yml](docker-compose.yml) 文件，通过 [Docker Compose](https://docs.docker.com/compose/) 启动容器。*

## 数据持久化

要在容器停止和重新启动后保留 PostgreSQL 数据，请将卷挂载到 `/var/lib/postgresql`。如需使用其他存储位置，可以调整卷映射。

> *[快速开始](#快速开始)中的命令已经挂载了用于持久化的卷。*

使用 SELinux 时，请更新宿主机挂载点的安全上下文，确保 Docker 能正常访问。

```bash
mkdir -p /srv/docker/postgresql
chcon -Rt svirt_sandbox_file_t /srv/docker/postgresql
```

## 信任本地连接

默认情况下，连接 PostgreSQL 服务器需要密码验证。如需信任本地网络发起的连接，可设置 `PG_TRUST_LOCALNET`。

```bash
docker run --name postgresql -itd --restart always \
  --env 'PG_TRUST_LOCALNET=true' \
  huchengsheng/postgresql:18.7
```

> **注意**
>
> 这里的本地网络是指容器接入的网络，范围取决于启动容器时的 `--net` 参数。使用默认配置时，此设置会信任同一 `docker0` 网桥上其他容器发起的连接。

## 设置 `postgres` 用户密码

默认情况下，`postgres` 用户没有密码，只能从本地登录 PostgreSQL 服务器。如需以 `postgres` 用户远程登录，请通过 `PG_PASSWORD` 设置密码。

```bash
docker run --name postgresql -itd --restart always \
  --env 'PG_PASSWORD=passw0rd' \
  huchengsheng/postgresql:18.7
```


> **注意**
>
> - 启用[数据持久化](#数据持久化)后，`PG_PASSWORD` 仅在首次运行时生效。
> - 仅 `latest` 和高于 `9.4-10` 的版本支持此功能。

## 创建数据库用户

启动容器时指定 `DB_USER` 和 `DB_PASS`，即可创建 PostgreSQL 数据库用户。

```bash
docker run --name postgresql -itd --restart always \
  --env 'DB_USER=dbuser' --env 'DB_PASS=dbuserpass' \
  huchengsheng/postgresql:18.7
```

> **注意事项**
>
> - 新用户可以远程登录。
> - 如果未指定用户密码，容器会报错。
> - 如果用户已存在，容器不会修改该用户。
> - 每次启动只能创建一个用户。

## 创建数据库

启动容器时指定 `DB_NAME` 即可创建 PostgreSQL 数据库。

```bash
docker run --name postgresql -itd --restart always \
  --env 'DB_NAME=dbname' \
  huchengsheng/postgresql:18.7
```

默认情况下，新数据库通过复制名为 `template1` 的标准系统数据库创建。可通过 `DB_TEMPLATE` 指定其他模板，详见[模板数据库](https://www.postgresql.org/docs/18/manage-ag-templatedbs.html)。

要一次创建多个数据库，请在 `DB_NAME` 中用逗号分隔名称。例如，下面的命令会创建 `dbname1` 和 `dbname2` 两个数据库。

*仅高于 `9.1-1` 的版本支持此功能。*

```bash
docker run --name postgresql -itd --restart always \
  --env 'DB_NAME=dbname1,dbname2' \
  huchengsheng/postgresql:18.7
```

## 授予用户数据库访问权限

同时设置 `DB_USER`、`DB_PASS` 和 `DB_NAME` 后，`DB_USER` 指定的用户将获得 `DB_NAME` 中所有数据库的访问权限。如果用户或数据库不存在，容器会自动创建。

```bash
docker run --name postgresql -itd --restart always \
  --env 'DB_USER=dbuser' --env 'DB_PASS=dbuserpass' \
  --env 'DB_NAME=dbname1,dbname2' \
  huchengsheng/postgresql:18.7
```

在上例中，`dbuser` 将获得 `dbname1` 和 `dbname2` 两个数据库的访问权限。

# 启用扩展

镜像还包含 [PostgreSQL 附加模块](https://www.postgresql.org/docs/18/contrib.html)。可通过 `DB_EXTENSION` 指定模块列表，多个模块名用逗号分隔。

```bash
docker run --name postgresql -itd \
  --env 'DB_NAME=db1,db2' --env 'DB_EXTENSION=unaccent,pg_trgm' \
  huchengsheng/postgresql:18.7
```

以上命令会启用 `unaccent` 和 `pg_trgm` 模块，作用于 `DB_NAME` 中列出的数据库，即 `db1` 和 `db2`。

> **注意**
>
> 该选项取代了已弃用的 `DB_UNACCENT` 参数。

## 创建复制用户

与创建数据库用户类似，启动容器时指定 `REPLICATION_USER` 和 `REPLICATION_PASS`，即可创建 PostgreSQL 复制用户。

```bash
docker run --name postgresql -itd --restart always \
  --env 'REPLICATION_USER=repluser' --env 'REPLICATION_PASS=repluserpass' \
  huchengsheng/postgresql:18.7
```

> **注意事项**
>
> - 新用户可以远程登录。
> - 如果未指定用户密码，容器会报错。
> - 如果用户已存在，容器不会修改该用户。
> - 每次启动只能创建一个用户。

*即使暂时不用复制功能，也建议预先创建复制用户，以便按需配置备用节点、生成快照或备份。*

## 搭建复制集群

默认情况下，容器启动后会作为复制集群的主节点运行。只要主节点上已有复制用户，就能在需要时扩展 PostgreSQL 数据库后端，无需停机。

先创建集群的主节点。

```bash
docker run --name postgresql-master -itd --restart always \
  --env 'DB_USER=dbuser' --env 'DB_PASS=dbuserpass' --env 'DB_NAME=dbname' \
  --env 'REPLICATION_USER=repluser' --env 'REPLICATION_PASS=repluserpass' \
  huchengsheng/postgresql:18.7
```

启动主节点时无需额外指定复制参数。

要创建备用节点，请将 `REPLICATION_MODE` 设为 `slave`，并指定 `REPLICATION_HOST`、`REPLICATION_PORT`、`REPLICATION_SSLMODE`、`REPLICATION_USER` 和 `REPLICATION_PASS`。

创建备用节点。

```bash
docker run --name postgresql-slave01 -itd --restart always \
  --link postgresql-master:master \
  --env 'REPLICATION_MODE=slave' --env 'REPLICATION_SSLMODE=prefer' \
  --env 'REPLICATION_HOST=master' --env 'REPLICATION_PORT=5432'  \
  --env 'REPLICATION_USER=repluser' --env 'REPLICATION_PASS=repluserpass' \
  huchengsheng/postgresql:18.7
```

*上例使用 Docker 容器链接，因此可在 `REPLICATION_HOST` 中使用别名 `master` 指向主节点。*

> **注意**
>
> - `REPLICATION_PORT` 的默认值为 `5432`。
> - `REPLICATION_SSLMODE` 的默认值为 `prefer`。
> - `REPLICATION_USER` 和 `REPLICATION_PASS` 应与主节点上的设置一致。
> - 使用[数据持久化](#数据持久化)时，停止并重新启动容器后，必须在环境中保留 `REPLICATION_MODE=slave` 才能继续作为备用节点运行。若缺少此设置，容器会关闭备用配置并允许写入，此时数据只更新到上次与主节点同步的位置。

至此，PostgreSQL 复制集群就建好了。可以通过添加更多备用节点来横向扩展。

使用 PostgreSQL 复制集群时请注意以下几点。

 - 只能在主节点上写入。
 - 备用节点只读。
 - 为提高性能，尽量将读取请求发往备用节点。

## 创建快照

与创建备用节点类似，指定 `REPLICATION_MODE=snapshot` 即可创建主节点的快照。

按[搭建复制集群](#搭建复制集群)中的步骤创建主节点后，运行以下命令生成快照。

```bash
docker run --name postgresql-snapshot -itd --restart always \
  --link postgresql-master:master \
  --env 'REPLICATION_MODE=snapshot' --env 'REPLICATION_SSLMODE=prefer' \
  --env 'REPLICATION_HOST=master' --env 'REPLICATION_PORT=5432'  \
  --env 'REPLICATION_USER=repluser' --env 'REPLICATION_PASS=repluserpass' \
  huchengsheng/postgresql:18.7
```

备用节点只读，主节点上的数据变化会通过流复制持续同步到备用节点。快照可读写，从主节点取得初始数据后就不再同步。

开发人员可以快速取得线上数据库的当前副本，用于开发和调试，避免更改线上实例的数据。

## 创建备份

与设置备用节点或生成快照类似，指定 `REPLICATION_MODE=backup` 即可备份主节点数据。

> 备份由 [pg_basebackup](https://www.postgresql.org/docs/18/app-pgbasebackup.html) 通过复制协议生成。

按[搭建复制集群](#搭建复制集群)中的步骤创建主节点后，运行以下命令备份该时点的数据。

```bash
docker run --name postgresql-backup -it --rm \
  --link postgresql-master:master \
  --env 'REPLICATION_MODE=backup' --env 'REPLICATION_SSLMODE=prefer' \
  --env 'REPLICATION_HOST=master' --env 'REPLICATION_PORT=5432'  \
  --env 'REPLICATION_USER=repluser' --env 'REPLICATION_PASS=repluserpass' \
  --volume /srv/docker/backups/postgresql.$(date +%Y%m%d%H%M%S):/var/lib/postgresql \
  huchengsheng/postgresql:18.7
```

生成备份后，容器会退出，主节点的数据备份保存在 `/srv/docker/backups/postgresql.XXXXXXXXXXXX/`。恢复时，使用 `/srv/docker/backups/postgresql.XXXXXXXXXXXX` 中的数据启动容器。

## 命令行参数

将各个服务器选项作为独立参数传入。包含空格的值要用引号括起，例如 `-c "cluster_name=maintenance test"`。未指定命令时，可用可选环境变量 `EXTRA_ARGS` 传入以空白分隔的选项，例如 `-c log_connections=on`。此变量默认为空，不解析 shell 引号。

可在 `docker run` 命令中为 `postgres` 指定参数，自定义服务器的启动方式。例如，以下命令会启用连接日志。

```bash
docker run --name postgresql -itd --restart always \
  huchengsheng/postgresql:18.7 -c log_connections=on
```

完整选项列表见 [postgres 文档](https://www.postgresql.org/docs/18/app-postgres.html)。

## 日志

默认情况下，PostgreSQL 服务器将日志写入标准输出。要写入文件，可按[命令行参数](#命令行参数)一节的说明传入 `-c logging_collector=on`。

```bash
docker run --name postgresql -itd --restart always \
  huchengsheng/postgresql:18.7 -c logging_collector=on
```

可以通过 `docker exec` 访问 PostgreSQL 日志。例如，运行以下命令。

```bash
docker exec -it postgresql tail -f /var/log/postgresql/postgresql-18-main.log
```

# 映射 UID 和 GID

容器创建的文件和进程归容器内部的 `postgres` 用户所有。Docker 未启用用户命名空间时，容器内 `postgres` 用户的 UID 和 GID 在宿主机上可能对应其他用户或组。

例如，宿主机上与容器内 `postgres` 用户具有相同 UID 或 GID 的用户，可能有权访问从宿主机挂载的持久卷中的数据，甚至终止容器启动的 `postgres` 服务器进程。

为避免此问题，可以分别通过 `USERMAP_UID` 和 `USERMAP_GID` 指定容器内 `postgres` 用户的 UID 和 GID。

例如，若要将容器内 `postgres` 用户的 UID 和 GID 都设为 `999`，可使用以下命令。

```bash
docker run --name postgresql -itd --restart always \
  --env 'USERMAP_UID=999' --env 'USERMAP_GID=999' \
  huchengsheng/postgresql:18.7
```

# 维护

## 升级

请保留 `composite_type_mismatch=error`。其他模式会放宽对不兼容复合类型值的检查。恢复写入前，查阅[发布说明](https://www.postgresql.org/docs/18/release-18-7.html)，确认哪些索引和 C 扩展受到影响。

将**父目录**卷挂载到 `/var/lib/postgresql`。补丁更新会沿用 `18/main`。如果目标目录不存在但检测到旧集群，可能会启动 `pg_upgrade`。请先停止所有写入，在独立环境恢复备份以验证其有效性，并在副本上演练主版本升级。入口脚本会安装旧版 PGDG 服务端和客户端，并沿用旧集群的校验和设置。两个版本都要安装兼容的扩展。请逐项检查自定义配置与身份验证规则，不要用旧配置文件整体覆盖新版默认配置。

如果启动时报告版本不符、目录不完整或发现 `18.upgrade-in-progress`，请停止重试。保留新旧目录及日志，检查挂载情况，将已验证的备份恢复到干净的卷后再重试。切勿通过删除标记强行启动。

查阅 [18.7 迁移说明](https://www.postgresql.org/docs/18/release-18-7.html)，确认哪些索引需要执行 `REINDEX`，并查看重新编译 C 扩展的指导。更新后请重新进行一次全量备份，旧的增量备份可能已损坏。

以下步骤仅适用于同一主版本内的补丁升级。

  1. 构建更新后的 Docker 镜像。

  ```bash
  docker build -t huchengsheng/postgresql:18.7 .
  ```

  2. 停止正在运行的容器。

  ```bash
  docker stop postgresql
  ```

  3. 删除已停止的容器。

  ```bash
  docker rm postgresql
  ```

  4. 用原数据卷和端口启动新镜像，并重新应用原有的环境配置。以快速开始中的数据卷为例。

  ```bash
  docker run --name postgresql -itd \
    --volume postgresql:/var/lib/postgresql --publish 5432:5432 \
    huchengsheng/postgresql:18.7
  ```

## 访问容器终端

调试或维护时可能需要进入容器终端。若 Docker 版本为 `1.3.0` 或更高，可通过 `docker exec` 在运行中的容器内启动 `bash`。

```bash
docker exec -it postgresql bash
```

## 测试本地构建

使用可以访问 PGDG 的临时 Docker 主机。测试会创建隔离卷，并重新安装前一个主版本以演练迁移。请分别在 Linux AMD64 和 ARM64 上运行。

```sh
docker build -t local/postgresql:18.7 .
bash scripts/test-volume.sh
bash scripts/integration.sh local/postgresql:18.7
bash scripts/upgrade.sh local/postgresql:18.7
```

集成测试涵盖 TLS、身份验证、重启、流复制回放、快照和物理备份恢复。迁移测试检查升级中断保护、数据行、扩展与校验和设置。生产环境中的扩展和表空间需在另行恢复的副本上验证。
