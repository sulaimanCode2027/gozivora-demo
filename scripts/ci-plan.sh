#!/bin/bash
# Used by GitHub Actions: decides which images must be rebuilt.
#   ci-plan.sh <event-name> <last-successful-commit or empty>
set -euo pipefail
cd "$(dirname "$0")/.."
EVENT="$1" BASE="${2:-}"
APPS="customer seller rider admin"
INFRA="postgres seaweedfs s3-init keycloak photon graphhopper prometheus grafana"

if [ "$EVENT" = workflow_dispatch ] || ! git cat-file -e "${BASE:-none}^{commit}" 2> /dev/null; then
  tags="api $APPS $INFRA" deploy=true # first run or manual run: build everything
else
  changed=$(git diff --name-only "$BASE" HEAD)
  tags=""
  grep -q '^api/' <<<"$changed" && tags="$tags api"
  for i in $INFRA; do grep -q "^infra/$i/" <<<"$changed" && tags="$tags $i"; done
  if grep -q '^web/' <<<"$changed"; then
    # Nx knows which apps are affected, also when only shared code changed
    affected=$(cd web && NX_DAEMON=false npx nx show projects --affected --json --base="$BASE" --head=HEAD | jq -r ".[]")
    for a in $APPS; do grep -qx "$a" <<<"$affected" && tags="$tags $a"; done
  fi
  deploy=false
  if [ -n "$tags" ] || grep -qx compose.yaml <<<"$changed"; then deploy=true; fi
fi

images=$(for t in $tags; do
  case $t in
    api) echo "$t api api/Dockerfile" ;;
    customer | seller) echo "$t web web/docker/Dockerfile.ssr" ;;
    rider | admin) echo "$t web web/docker/Dockerfile.csr" ;;
    *) echo "$t infra/$t infra/$t/Dockerfile" ;;
  esac
done | jq -Rnc '[inputs | split(" ") | {tag: .[0], context: .[1], dockerfile: .[2]}]')

echo "images=$images"
echo "deploy=$deploy"
