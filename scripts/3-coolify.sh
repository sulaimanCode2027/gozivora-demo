#!/bin/bash
# Run on the VPS: creates the secrets, the Coolify project with all domains, and deploys it.
#   sudo COOLIFY_TOKEN=xxx bash scripts/3-coolify.sh YOUR_GITHUB_NAME/gozivora-demo gozivora-demo.com
set -euo pipefail
cd "$(dirname "$0")/.."
REPO="${1:?Usage: 3-coolify.sh <github-name>/<repo> <domain>}"
DOMAIN="${2:?Usage: 3-coolify.sh <github-name>/<repo> <domain>}"
: "${COOLIFY_TOKEN:?Set COOLIFY_TOKEN}"
COOLIFY_API="${COOLIFY_API:-http://localhost:8000/api/v1}"
IMAGE="ghcr.io/$(tr '[:upper:]' '[:lower:]' <<<"$REPO")"

api() { # api METHOD PATH [JSON]
  local out code
  out=$(curl -sS -w '\n%{http_code}' -X "$1" "$COOLIFY_API$2" -H "Authorization: Bearer $COOLIFY_TOKEN" \
    -H "Accept: application/json" -H "Content-Type: application/json" ${3:+--data "$3"})
  code=${out##*$'\n'}
  [[ $code == 2* ]] || { echo "Coolify answered $code to $1 $2: ${out%$'\n'*}" >&2; return 1; }
  echo "${out%$'\n'*}"
}

# 1. Can the server download the images without a login?
token=$(curl -s "${GHCR:-https://ghcr.io}/token?scope=repository:${IMAGE#ghcr.io/}:pull" | jq -r '.token // empty')
for tag in postgres seaweedfs s3-init keycloak photon graphhopper api customer seller rider admin prometheus grafana; do
  curl -sf -o /dev/null -H "Authorization: Bearer $token" \
    -H "Accept: application/vnd.oci.image.index.v1+json, application/vnd.oci.image.manifest.v1+json, application/vnd.docker.distribution.manifest.v2+json" \
    "${GHCR:-https://ghcr.io}/v2/${IMAGE#ghcr.io/}/manifests/$tag" \
    || { echo "Cannot download $IMAGE:$tag. Wait for the GitHub Actions run to finish and make the package public."; exit 1; }
done
echo "All images are public."

# 2. Secrets. An existing .env is kept, so running this again never changes a password.
if [ ! -f .env ]; then
  umask 077
  sed "s|^DOMAIN=.*|DOMAIN=$DOMAIN|; s|^IMAGE=.*|IMAGE=$IMAGE|" .env.example > .env
  while grep -q __GENERATE__ .env; do sed -i "0,/__GENERATE__/s//$(openssl rand -hex 16)/" .env; done
  echo "Created .env with new passwords."
fi

# 3. Project and application
server=$(api GET /servers | jq -r '.[0].uuid')
app=$(api GET /applications | jq -r '[.[] | select(.name == "gozivora")][0].uuid // empty')
if [ -z "$app" ]; then
  project=$(api POST /projects '{"name":"GoZivora"}' | jq -r .uuid)
  app=$(api POST /applications/public "$(jq -nc --arg p "$project" --arg s "$server" --arg r "https://github.com/$REPO" --arg d "$DOMAIN" '{
    project_uuid: $p, server_uuid: $s, environment_name: "production", name: "gozivora",
    git_repository: $r, git_branch: "main", build_pack: "dockercompose",
    base_directory: "/", docker_compose_location: "/compose.yaml",
    is_auto_deploy_enabled: false, instant_deploy: false,
    traefik_certificate_resolver: "none",
    docker_compose_domains: [
      {name: "gz-customer", domain: "https://\($d):4000,https://www.\($d):4000", redirect: "non-www"},
      {name: "gz-seller",   domain: "https://seller.\($d):4000"},
      {name: "gz-rider",    domain: "https://rider.\($d):80"},
      {name: "gz-admin",    domain: "https://admin.\($d):80"},
      {name: "gz-api",      domain: "https://api.\($d):8080"},
      {name: "gz-keycloak", domain: "https://auth.\($d):8080"},
      {name: "gz-seaweedfs",domain: "https://files.\($d):8333"},
      {name: "gz-grafana",  domain: "https://grafana.\($d):3000"},
      {name: "gz-mailpit",  domain: "https://mailpit.\($d):8025"}
    ]}')" | jq -r .uuid)
  echo "Created the application in Coolify."
  sleep 15 # Coolify reads compose.yaml from GitHub in the background
fi

# 4. Environment variables from .env
api PATCH "/applications/$app/envs/bulk" "$(grep -E '^[A-Z0-9_]+=' .env | jq -Rnc \
  '{data: [inputs | capture("^(?<key>[^=]+)=(?<value>.*)$") | . + {is_literal: true}]}')" > /dev/null

# 5. Deploy
api POST "/deploy?uuid=$app" > /dev/null
cat <<TXT

Deployment started. Watch it in Coolify > Projects > GoZivora.

Add these in GitHub > repository > Settings > Secrets and variables > Actions:
  COOLIFY_URL       https://coolify.$DOMAIN
  COOLIFY_APP_UUID  $app
  COOLIFY_TOKEN     a second Coolify token with only the "deploy" permission

All passwords are in $(pwd)/.env. Keep a copy in a password manager.
TXT
