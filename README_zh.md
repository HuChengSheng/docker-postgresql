# PostgreSQL 双架构镜像

[README](README.md) | [中文文档](README_zh.md)

这里以 **18.7** 为例。Docker 会根据 Linux 主机选择 AMD64 或 ARM64 镜像。部署时使用完整版本号，先确认要维护的系列。

已发布版本包括 [19.0](https://github.com/HuChengSheng/docker-postgresql/releases/tag/19.0) · [18.7](https://github.com/HuChengSheng/docker-postgresql/releases/tag/18.7) · [17.12](https://github.com/HuChengSheng/docker-postgresql/releases/tag/17.12) · [16.16](https://github.com/HuChengSheng/docker-postgresql/releases/tag/16.16) · [15.20](https://github.com/HuChengSheng/docker-postgresql/releases/tag/15.20)。

```sh
docker pull huchengsheng/postgresql:18.7
# 也可以从 GitHub Container Registry 拉取
docker pull ghcr.io/huchengsheng/postgresql:18.7
```

已发布的 18.7 镜像不含 [PR #5](https://github.com/HuChengSheng/docker-postgresql/pull/5) 合入的额外数据卷保护、升级中断处理、校验和兼容性和多词参数修复。相关代码已进入 [18 分支](https://github.com/HuChengSheng/docker-postgresql/tree/18)，请以之后正式发布的版本说明为准。

## 启动本地测试库

以下示例使用新卷，不把数据库端口开放到主机。请先确认容器名和卷名没有被现有实例占用。

```sh
docker run -d --name pg18-demo \
  -v pg18-demo-data:/var/lib/postgresql \
  huchengsheng/postgresql:18.7
docker exec pg18-demo pg_isready -U postgres
docker exec pg18-demo psql -U postgres -c 'SELECT version();'
```

若数据库还在初始化，请等待就绪后再运行查询。使用 `docker logs --tail 100 pg18-demo` 查看日志。重新创建容器时挂载同一个卷，数据位于卷内的 `18/main`。

## 初始化与访问

| 变量 | 用途 |
| --- | --- |
| `PG_PASSWORD` | 初始化时设置 postgres 管理员口令 |
| `DB_USER`、`DB_PASS` | 创建应用账号并配置口令 |
| `DB_NAME` | 指定需要创建的数据库，多个名称以逗号分隔 |
| `DB_EXTENSION` | 为目标数据库启用相应的扩展，例如 `unaccent` |

生产环境请使用受保护的凭据和受限的网络。不要将真实口令提交到仓库。修改现有账号的密码应在数据库内执行，避免依赖重新初始化。

## 备份与升级

- 可运行 `docker exec pg18-demo pg_dumpall -U postgres > pg18-backup.sql` 导出逻辑备份。保护备份文件，并在独立测试库上验证恢复和关键记录。
- 挂载父目录 `/var/lib/postgresql`。同一主版本升级前先验证备份。跨主版本时先停止写入，复制数据卷，检查扩展与校验和设置，并在副本上演练 `pg_upgrade`。
- 升级中断时保留旧集群、日志和迁移标记，先查清原因。不要直接删除标记，也不要用低版本镜像打开已升级的数据目录。

[流复制](README.md#setting-up-a-replication-cluster) · [升级说明](README.md#upgrading) · [官方版本支持表](https://www.postgresql.org/support/versioning/) · [发布检查](maintenance/RELEASE.md)
