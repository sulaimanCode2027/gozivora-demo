#!/bin/sh
# Healthy only when SeaweedFS can actually serve reads.
# 1) S3 gateway up  2) volume server up  3) a real object read works.
# Step 3 matters: after a restart the gateway reports OK a few seconds before
# the master knows where the volumes are, and reads fail with HTTP 500.
# 404 is accepted so the very first boot (before init-buckets.sh has created
# the marker object) is still considered healthy.
wget -q -O /dev/null http://127.0.0.1:8333/healthz || exit 1
wget -q -O /dev/null http://127.0.0.1:8080/healthz || exit 1
wget -S -O /dev/null "http://127.0.0.1:8333/${S3_HEALTH_BUCKET:-store-logos}/.healthcheck" 2>&1 \
  | grep -qE 'HTTP/1\.[01] (200|404)'
