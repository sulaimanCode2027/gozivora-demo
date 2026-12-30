#!/bin/bash
# Run on the VPS: DNS records, HTTPS certificate, SSL mode and cache rules. Safe to run again.
#   sudo CF_API_TOKEN=xxx bash scripts/2-cloudflare.sh gozivora-demo.com 51.103.16.132
set -euo pipefail
DOMAIN="${1:?Usage: 2-cloudflare.sh <domain> <server-ip>}"
IP="${2:?Usage: 2-cloudflare.sh <domain> <server-ip>}"
: "${CF_API_TOKEN:?Set CF_API_TOKEN}"
CF_API="${CF_API:-https://api.cloudflare.com/client/v4}"
PROXY_DIR="${PROXY_DIR:-/data/coolify/proxy}"
[ -w "$(dirname "$PROXY_DIR")" ] || { echo "Install Coolify first and run this script with sudo"; exit 1; }

cf() { # cf METHOD PATH [JSON] -> prints .result, stops on errors
  local out
  out=$(curl -sS -X "$1" "$CF_API$2" -H "Authorization: Bearer $CF_API_TOKEN" -H "Content-Type: application/json" ${3:+--data "$3"})
  if [ "$(jq -r .success <<<"$out")" != true ]; then
    echo "Cloudflare refused $1 $2: $(jq -c .errors <<<"$out")" >&2
    return 1
  fi
  jq -c .result <<<"$out"
}

ZONE=$(cf GET "/zones?name=$DOMAIN" | jq -r '.[0].id // empty')
[ -n "$ZONE" ] || { echo "$DOMAIN is not in this Cloudflare account, or the token may not read it"; exit 1; }

echo "1/4 DNS records"
for host in "$DOMAIN" www."$DOMAIN" {rider,seller,admin,api,auth,files,grafana,mailpit,coolify}."$DOMAIN"; do
  # Only A, AAAA and CNAME records of these names are replaced. E-mail records (MX, TXT) are never touched.
  existing=$(cf GET "/zones/$ZONE/dns_records?name=$host&per_page=100" | jq -c '[.[] | select(.type == "A" or .type == "AAAA" or .type == "CNAME")]')
  if [ "$(jq -r 'map("\(.type) \(.content) \(.proxied)") | join(",")' <<<"$existing")" = "A $IP true" ]; then
    echo "  $host: ok"
    continue
  fi
  for id in $(jq -r '.[].id' <<<"$existing"); do cf DELETE "/zones/$ZONE/dns_records/$id" > /dev/null; done
  cf POST "/zones/$ZONE/dns_records" "$(jq -nc --arg n "$host" --arg ip "$IP" '{type:"A", name:$n, content:$ip, proxied:true, ttl:1}')" > /dev/null
  echo "  $host -> $IP"
done

echo "2/4 Origin certificate (Cloudflare to server, valid 15 years)"
mkdir -p "$PROXY_DIR/certs" "$PROXY_DIR/dynamic"
if [ ! -s "$PROXY_DIR/certs/$DOMAIN.cert" ]; then
  umask 077
  openssl req -new -newkey rsa:2048 -nodes -subj "/CN=$DOMAIN" -keyout "$PROXY_DIR/certs/$DOMAIN.key" -out /tmp/origin.csr 2> /dev/null
  cf POST /certificates "$(jq -nc --rawfile csr /tmp/origin.csr --arg d "$DOMAIN" \
    '{csr:$csr, hostnames:[$d, "*." + $d], request_type:"origin-rsa", requested_validity:5475}')" \
    | jq -r .certificate > /tmp/origin.cert
  mv /tmp/origin.cert "$PROXY_DIR/certs/$DOMAIN.cert"
  umask 022
fi
cat > "$PROXY_DIR/dynamic/$DOMAIN.yaml" <<YAML
tls:
  certificates:
    - certFile: /traefik/certs/$DOMAIN.cert
      keyFile: /traefik/certs/$DOMAIN.key
YAML

echo "3/4 SSL and browser settings"
setting() { cf PATCH "/zones/$ZONE/settings/$1" "{\"value\":$2}" > /dev/null && echo "  $1 = $2"; }
setting ssl '"strict"'
setting always_use_https '"on"'
setting min_tls_version '"1.2"'
setting browser_cache_ttl 0 # 0 = respect the Cache-Control header of the app

echo "4/4 Cache rules"
rules=$(jq -nc --arg d "$DOMAIN" '{rules: [
  { description: "Never cache API, login and admin tools",
    expression: ("(http.host in {" + (["api","auth","files","grafana","mailpit","coolify"] | map("\"" + . + "." + $d + "\"") | join(" ")) + "})"),
    action: "set_cache_settings", action_parameters: {cache: false} },
  { description: "Cache public pages when the app allows it",
    expression: ("(http.host in {\"" + $d + "\" \"seller." + $d + "\"})"),
    action: "set_cache_settings",
    action_parameters: {cache: true, edge_ttl: {mode: "bypass_by_default"}, browser_ttl: {mode: "respect_origin"}} }
]}')
cf PUT "/zones/$ZONE/rulesets/phases/http_request_cache_settings/entrypoint" "$rules" > /dev/null

echo "Done."
