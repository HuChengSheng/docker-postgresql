#!/usr/bin/env bash
# Run from a full checkout, after committing the evidence for this candidate.
set -euo pipefail
fail() { echo "Release check failed. $*" >&2; exit 1; }
version=${1:?Supply the numeric version}
[[ $version =~ ^[1-9][0-9]*\.(0|[1-9][0-9]*)$ ]] || fail 'Invalid release version.'
[[ $(cat VERSION) == "$version" ]] || fail 'VERSION does not match the tag.'
series=${version%.*}
grep -Fxq "ARG PG_VERSION=$series" Dockerfile || fail 'Dockerfile does not match the release.'
if git show-ref --verify --quiet "refs/tags/$version"; then
  [[ $(git rev-parse "refs/tags/$version^{commit}") == "$(git rev-parse HEAD)" ]] ||
    fail 'An existing tag points to a different commit.'
fi
report="maintenance/reports/$series/$version"
notes="maintenance/releases/$version.md"
for path in "$report.md" "$report.json" "$notes"; do
  if [[ ! -s $path ]] || ! git cat-file -e "HEAD:$path"; then fail "Missing committed file $path."; fi
done
git diff --quiet HEAD -- VERSION Dockerfile maintenance scripts .github/workflows || fail 'Commit all candidate changes first.'
if grep -P '[\x{4e00}-\x{9fff}]' "$notes" "$report.md" >/dev/null; then
  fail 'Write the release and report in English.'
fi
jq -e --arg version "$version" --argjson required '["build","startup","version","persistence","restart","backup","restore","pg_isready","initialization","users","databases","extensions","tls","replication","pg_upgrade","checksums","volume_guards","arguments"]' '
  .version == $version and
  (.tested_commit | test("^[a-f0-9]{40}$")) and
  .upstream_diff == "pass" and .static == "pass" and
  (.platforms | keys == ["amd64","arm64"]) and
  all(.platforms[];
    (.mode == "native" or .mode == "qemu") and
    (.digest | test("^sha256:[0-9a-f]{64}$")) and
    (. as $platform | all($required[]; $platform[.] == "pass"))) and
  .platforms.amd64.digest != .platforms.arm64.digest
' "$report.json" >/dev/null || fail 'Missing or incomplete validation results.'
tested=$(jq -er '.tested_commit' "$report.json")
git merge-base --is-ancestor "$tested" HEAD || fail 'The tested commit is missing.'
git diff --quiet "$tested" HEAD -- . ':!maintenance/reports' ':!maintenance/releases' ||
  fail 'Candidate changed after testing. Repeat validation on the new commit.'
previous=$(git tag --list "$series.*" | awk -F. -v v="$series" -v tag="$version" '
  $0 != tag && $NF ~ /^(0|[1-9][0-9]*)$/ && substr($0,1,length($0)-length($NF)-1)==v
' | sort -V | tail -1)
if [[ -n $previous ]]; then
  (( ${version##*.} > ${previous##*.} )) || fail "Refusing to publish behind $previous."
fi
jq -e --arg prev "$previous" '.previous == $prev' "$report.json" >/dev/null ||
  fail 'Verify the previous release or fetch missing tags.'
while read -r line baseline commit pr; do
  [[ $line == "$series" ]] || continue
  if [[ -z $previous ]] || (( ${previous##*.} < ${baseline##*.} )); then fail "Missing baseline $baseline."; fi
  git merge-base --is-ancestor "$commit" "$tested" || fail "The tested commit must include PR #$pr."
  if [[ $previous == "$baseline" ]]; then
    grep -Fq "/pull/$pr)" "$notes" || fail "Explain the changes from PR #$pr in the release notes."
  fi
done < maintenance/required-fixes.txt
echo "Release checks passed for PostgreSQL $version at $(git rev-parse HEAD)."
