#!/bin/bash
# Run anywhere: checks every public address.   bash scripts/4-check.sh gozivora-demo.com
D="${1:?Usage: 4-check.sh <domain>}"
failed=0
check() { # check NAME URL EXPECTED_TEXT
  if curl -sL --max-time 15 "$2" | grep -q "$3"; then echo "ok    $1  $2"; else echo "FAIL  $1  $2"; failed=1; fi
}
check "customer (server-rendered)" "https://$D/" "Casa Pizza"
check "seller"      "https://seller.$D/" "Sell with GoZivora"
check "rider"       "https://rider.$D/" "gz-root"
check "admin"       "https://admin.$D/" "gz-root"
check "api + redis" "https://api.$D/api/public/stores" "casa-pizza"
check "address search (photon)" "https://api.$D/api/public/geo/search?q=casablanca" "FeatureCollection"
check "routing (graphhopper)" "https://api.$D/api/public/geo/route?fromLat=33.589&fromLon=-7.603&toLat=33.57&toLon=-7.62" "distance"
check "keycloak"    "https://auth.$D/realms/gozivora/.well-known/openid-configuration" "https://auth.$D/realms/gozivora"
check "file storage" "https://files.$D/store-logos/.healthcheck" "ok"
check "grafana"     "https://grafana.$D/login" "Grafana"
curl -s -o /dev/null "https://$D/"
echo "Cloudflare cache for the home page: $(curl -sI "https://$D/" | tr -d '\r' | grep -i '^cf-cache-status' || echo 'no header, Cloudflare is not in front')"
exit $failed
