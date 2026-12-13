#!/usr/bin/env bash
# Use synthetic marker files only. No postgres process or host deployment is touched.
set -eo pipefail
export PG_APP_HOME="$PWD/runtime"
PG_HOME=$(mktemp -d)
trap 'rm -rf -- "$PG_HOME"' EXIT
PG_VERSION=$(cut -d. -f1 VERSION)
PG_DATADIR="$PG_HOME/$PG_VERSION/main"
# shellcheck source=runtime/functions
source "$PG_APP_HOME/functions"
reject() {
  if validate_cluster; then
    echo "Expected a refusal for $1" >&2
    exit 1
  fi
}
validate_cluster
mkdir -p "$PG_DATADIR"
validate_cluster
echo sample > "$PG_DATADIR/partial"
reject 'partial initialization'
echo "$((PG_VERSION-1))" > "$PG_DATADIR/PG_VERSION"
reject 'incorrect version'
echo "$PG_VERSION" > "$PG_DATADIR/PG_VERSION"
validate_cluster
touch "$PG_HOME/$PG_VERSION.upgrade-in-progress"
reject 'incomplete upgrade with a target PG_VERSION'
[[ $(cat "$PG_DATADIR/partial") == sample ]]
echo 'PASS volume preflight'
