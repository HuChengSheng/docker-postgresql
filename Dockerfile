FROM ubuntu:noble-20261120.1

LABEL maintainer="admin@hardcodes.cn"

ARG PG_VERSION=19

ENV PG_APP_HOME="/etc/docker-postgresql" \
    PG_VERSION=${PG_VERSION} \
    PG_USER=postgres \
    PG_HOME=/var/lib/postgresql \
    PG_RUNDIR=/run/postgresql \
    PG_LOGDIR=/var/log/postgresql \
    PG_CERTDIR=/etc/postgresql/certs

ENV PG_BINDIR=/usr/lib/postgresql/${PG_VERSION}/bin \
    PG_DATADIR=${PG_HOME}/${PG_VERSION}/main

COPY VERSION ${PG_APP_HOME}/VERSION
RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install --no-install-recommends -y \
      acl sudo locales ca-certificates wget \
 && wget -O /etc/apt/keyrings/postgres.asc https://www.postgresql.org/media/keys/ACCC4CF8.asc \
 && echo 'deb [signed-by=/etc/apt/keyrings/postgres.asc] https://apt.postgresql.org/pub/repos/apt noble-pgdg main' > /etc/apt/sources.list.d/pgdg.list \
 && apt-get update \
 && release="$(tr -d '\r\n' < "${PG_APP_HOME}/VERSION")" \
 && DEBIAN_FRONTEND=noninteractive apt-get install --no-install-recommends -y postgresql-common \
 && echo 'create_main_cluster = false' >> /etc/postgresql-common/createcluster.conf \
 && DEBIAN_FRONTEND=noninteractive apt-get install --no-install-recommends -y \
      "postgresql-${PG_VERSION}=${release}-*" "postgresql-client-${PG_VERSION}=${release}-*" \
 && "${PG_BINDIR}/postgres" --version | grep -F "PostgreSQL) ${release} " \
 && update-locale LANG=C.UTF-8 LC_MESSAGES=POSIX \
 && locale-gen en_US.UTF-8 \
 && mkdir -p /etc/postgresql/${PG_VERSION}/main \
 && ln -s ${PG_DATADIR}/postgresql.conf /etc/postgresql/${PG_VERSION}/main/postgresql.conf \
 && ln -s ${PG_DATADIR}/pg_hba.conf /etc/postgresql/${PG_VERSION}/main/pg_hba.conf \
 && ln -s ${PG_DATADIR}/pg_ident.conf /etc/postgresql/${PG_VERSION}/main/pg_ident.conf \
 && rm -rf /var/lib/apt/lists/*

COPY runtime/ ${PG_APP_HOME}/
COPY --chmod=755 entrypoint.sh /sbin/entrypoint.sh

EXPOSE 5432/tcp
WORKDIR ${PG_HOME}
ENTRYPOINT ["/sbin/entrypoint.sh"]
