#!/usr/bin/env bash
# Run from the checkout with a locally built image and a disposable network.
set -euo pipefail
image=${1:?supply the image to test}
version=$(tr -d '\r\n' < VERSION)
major=${version%%.*}
id="verify-pg-$major-$$"
certs=$(mktemp -d)
primary="$id-main"
cleanup() {
  for node in main standby backup restore snapshot; do
    docker rm -fv "$id-$node" >/dev/null 2>&1 || true
  done
  docker network rm "$id" >/dev/null
  docker volume rm "$id-data" "$id-copy" >/dev/null
  rm -f "$certs/server.key" "$certs/server.crt"
  rmdir "$certs"
}
docker network create "$id" >/dev/null
docker volume create "$id-data" >/dev/null
docker volume create "$id-copy" >/dev/null
trap cleanup EXIT
openssl req -x509 -nodes -newkey rsa:2048 -days 1 -subj /CN=localhost \
  -keyout "$certs/server.key" -out "$certs/server.crt" 2>/dev/null
ready() {
  for ((n=0; n<120; n++)); do
    if docker exec "$1" sh -ec 'test "$(head -n 1 "$PG_DATADIR/postmaster.pid")" = 1 && pg_isready -U postgres -q' 2>/dev/null; then return; fi
    if [[ $(docker inspect -f '{{.State.Running}}' "$1") != true ]]; then break; fi
    sleep 1
  done
  docker logs "$1" >&2
  return 1
}
sql() { docker exec "$1" psql -X -v ON_ERROR_STOP=1 -U postgres -d verify -Atqc "$2"; }
docker create --name "$primary" --network "$id" -v "$id-data:/var/lib/postgresql" \
  -e PG_SSL=on -e USERMAP_UID=2001 -e USERMAP_GID=2001 \
  -e DB_USER=owner1 -e DB_PASS=localtest -e DB_NAME=verify -e DB_EXTENSION=unaccent,pg_trgm \
  -e REPLICATION_USER=stream -e REPLICATION_PASS=localreplica "$image" -c checkpoint_timeout=30s -c "cluster_name=maintenance test" >/dev/null
docker cp "$certs" "$primary:/etc/postgresql/certs"
docker start "$primary" >/dev/null
ready "$primary"
sql "$primary" 'SELECT version()'
[[ $(sql "$primary" 'SHOW cluster_name') == 'maintenance test' ]]
[[ $(sql "$primary" 'SHOW server_version') == "$version "* ]]
[[ $(sql "$primary" "SELECT count(*) FROM pg_extension WHERE extname in ('unaccent','pg_trgm')") == 2 ]]
[[ $(docker exec "$primary" id -u postgres) == 2001 ]]
[[ $(docker exec "$primary" id -g postgres) == 2001 ]]
[[ $(docker exec -e PGPASSWORD=localtest -e PGSSLMODE=require "$primary" psql -h "$primary" -U owner1 -d verify -Atqc 'select ssl from pg_stat_ssl where pid=pg_backend_pid()') == t ]]
if docker exec -e PGPASSWORD=invalid -e PGSSLMODE=require "$primary" psql -h "$primary" -U owner1 -d verify -Atqc 'select 1' >/dev/null 2>&1; then
  echo 'Invalid password accepted' >&2
  exit 1
fi
sql "$primary" 'CREATE TABLE probe(i int); INSERT INTO probe VALUES (41)'
docker restart -t 60 "$primary" >/dev/null
ready "$primary"
[[ $(sql "$primary" 'SELECT i FROM probe') == 41 ]]
echo "PASS init, extensions, role, TLS, UID/GID, restart and persistence"
replica=(--network "$id" -e "REPLICATION_HOST=$primary" -e REPLICATION_USER=stream -e REPLICATION_PASS=localreplica -e REPLICATION_SSLMODE=require)
docker run -d --name "$id-standby" "${replica[@]}" -e REPLICATION_MODE=slave "$image" >/dev/null
ready "$id-standby"
[[ $(sql "$id-standby" 'SELECT pg_is_in_recovery()') == t ]]
sql "$primary" 'INSERT INTO probe VALUES (42)'
for ((n=0; n<60; n++)); do
  if [[ $(sql "$id-standby" 'SELECT max(i) FROM probe') == 42 ]]; then break; fi
  sleep 1
done
[[ $(sql "$id-standby" 'SELECT count(*) FROM probe') == 2 ]]
echo "PASS streaming replication"
docker run -d --name "$id-snapshot" "${replica[@]}" -e REPLICATION_MODE=snapshot "$image" >/dev/null
ready "$id-snapshot"
[[ $(sql "$id-snapshot" 'SELECT sum(i) FROM probe') == 83 ]]
echo "PASS snapshot"
docker run --name "$id-backup" "${replica[@]}" -v "$id-copy:/var/lib/postgresql" -e REPLICATION_MODE=backup "$image"
docker run -d --name "$id-restore" --network "$id" -v "$id-copy:/var/lib/postgresql" "$image" >/dev/null
ready "$id-restore"
[[ $(sql "$id-restore" 'SELECT sum(i) FROM probe') == 83 ]]
echo "PASS physical backup and restore"
