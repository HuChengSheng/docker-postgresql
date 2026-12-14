#!/usr/bin/env bash
# Render from the checked-out version. Never execute Markdown as shell code.
set -euo pipefail
version=${GIT_TAG:-${1:-}}
digest=${DIGEST:-${2:-}}
[[ $version =~ ^[1-9][0-9]*\.(0|[1-9][0-9]*)$ && $version == "$(cat VERSION)" ]] || exit 1
[[ $digest =~ ^sha256:[a-f0-9]{64}$ ]] || exit 1
series=${version%.*}
base="https://github.com/HuChengSheng/docker-postgresql/blob/$version"
printf 'PostgreSQL **%s** runs on Linux AMD64 and ARM64.\n\n' "$version"
cat "maintenance/releases/$version.md"
cat <<END

## Pull the image

\`\`\`sh
docker pull huchengsheng/postgresql:$version
docker pull ghcr.io/huchengsheng/postgresql:$version
\`\`\`

Both registries serve the same image index, \`$digest\`.

Keep the parent volume mounted at \`/var/lib/postgresql\`. Back up and test a restore before upgrading. Review the [major upgrade guide](https://www.postgresql.org/docs/current/upgrading.html) before changing major versions.

[Deployment guide]($base/README.md) · [Validation report]($base/maintenance/reports/$series/$version.md)
END
