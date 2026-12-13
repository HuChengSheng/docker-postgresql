#!/usr/bin/env bash
# Rehearse the upgrade in a fresh disposable volume, never a deployment volume.
set -euo pipefail
image=${1:?supply the target image}
shift
major=$(cut -d. -f1 VERSION)
old=$((major-1))
id="verify-upgrade-$major-$$"
volume=$(docker volume create)
cleanup() {
  docker rm -fv "$id" >/dev/null 2>&1 || true
  docker volume rm "$volume" >/dev/null
}
trap cleanup EXIT
mount="$volume:/var/lib/postgresql"
# Provision an isolated older cluster with the opposite checksum default.
docker run --rm -v "$mount" "$@" "$image" bash -euc '
  old=$1
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq
  apt-get install --no-install-recommends -qq -y "postgresql-$old" "postgresql-client-$old"
  bin=/usr/lib/postgresql/$old/bin
  dir="$PG_HOME/$old/main"
  flags=()
  if (( PG_VERSION < 18 )); then flags+=(--data-checksums); fi
  if (( old >= 18 )); then flags+=(--no-data-checksums); fi
  sudo -u postgres "$bin/initdb" -D "$dir" --encoding=UTF8 --auth=trust "${flags[@]}" >/dev/null
  sudo -u postgres "$bin/pg_ctl" -D "$dir" -w start
  "$bin/psql" -U postgres -v ON_ERROR_STOP=1 -c "CREATE TABLE proof(id int); INSERT INTO proof VALUES (42); CREATE EXTENSION unaccent;"
  sudo -u postgres "$bin/pg_ctl" -D "$dir" -w stop
  touch "$PG_HOME/$PG_VERSION.upgrade-in-progress"
' _ "$old"
if refusal=$(docker run --rm -v "$mount" "$image" 2>&1); then
  echo 'Unexpected restart with an upgrade marker' >&2
  exit 1
fi
[[ $refusal == *'Previous pg_upgrade did not finish'* ]] || { echo "$refusal" >&2; exit 1; }
docker run --rm -v "$mount" "$image" bash -ec 'rm "$PG_HOME/$PG_VERSION.upgrade-in-progress"'
docker run -d --name "$id" -v "$mount" "$@" "$image" >/dev/null
for ((i=0;i<360;i++)); do
  if docker exec "$id" sh -ec 'test "$(head -n 1 "$PG_DATADIR/postmaster.pid")" = 1 && pg_isready -q -U postgres' 2>/dev/null; then break; fi
  if [[ $(docker inspect -f '{{.State.Running}}' "$id") != true ]]; then break; fi
  sleep 1
done
docker logs "$id"
sql() { docker exec "$id" psql -U postgres -AtX -v ON_ERROR_STOP=1 -c "$1"; }
[[ $(sql 'SELECT id FROM proof') == 42 ]]
[[ $(sql "SELECT count(*) FROM pg_extension WHERE extname='unaccent'") == 1 ]]
[[ $(sql 'SHOW server_version') == "$(cat VERSION) "* ]]
expected=off
if (( major < 18 )); then expected=on; fi
[[ $(sql 'SHOW data_checksums') == "$expected" ]]
docker exec "$id" bash -ec 'test ! -e "$PG_HOME/$PG_VERSION.upgrade-in-progress" && test -s "$PG_HOME/$1/main/PG_VERSION"' _ "$old"
echo "PASS pg_upgrade $old -> $major, checksums $expected, data and extension retained"
