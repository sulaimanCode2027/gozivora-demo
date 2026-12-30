#!/bin/sh
# SeaweedFS single-node server with an S3 gateway.
# Builds the S3 identity file from env vars at start-up (no secrets in git),
# then runs master + volume + filer + S3 in one process.
set -eu

: "${S3_ADMIN_ACCESS_KEY:?S3_ADMIN_ACCESS_KEY is required}"
: "${S3_ADMIN_SECRET_KEY:?S3_ADMIN_SECRET_KEY is required}"
: "${S3_APP_ACCESS_KEY:?S3_APP_ACCESS_KEY is required}"
: "${S3_APP_SECRET_KEY:?S3_APP_SECRET_KEY is required}"
: "${S3_BUCKETS:?S3_BUCKETS is required}"
S3_PUBLIC_BUCKETS="${S3_PUBLIC_BUCKETS:-}"
CONFIG_DIR="${SEAWEEDFS_CONFIG_DIR:-/etc/seaweedfs}"
DATA_DIR="${SEAWEEDFS_DATA_DIR:-/data}"

# "a b" -> "\"Read:a\",\"Read:b\""
actions() { # $1 = space-separated actions, $2 = space-separated buckets
  out=""
  for b in $2; do for a in $1; do out="$out\"$a:$b\","; done; done
  printf '%s' "${out%,}"
}

mkdir -p "$CONFIG_DIR" "$DATA_DIR"
umask 077
cat > "$CONFIG_DIR/s3.json" <<JSON
{
  "identities": [
    {
      "name": "anonymous",
      "actions": [ $(actions "Read" "$S3_PUBLIC_BUCKETS") ]
    },
    {
      "name": "admin",
      "credentials": [ { "accessKey": "$S3_ADMIN_ACCESS_KEY", "secretKey": "$S3_ADMIN_SECRET_KEY" } ],
      "actions": [ "Admin", "Read", "List", "Tagging", "Write" ]
    },
    {
      "name": "gozivora-api",
      "credentials": [ { "accessKey": "$S3_APP_ACCESS_KEY", "secretKey": "$S3_APP_SECRET_KEY" } ],
      "actions": [ $(actions "Read Write List Tagging" "$S3_BUCKETS") ]
    }
  ]
}
JSON

# Drop root (same as the official image's entrypoint): run as user "seaweed"
RUN_AS=""
if [ "$(id -u)" = "0" ] && command -v su-exec >/dev/null 2>&1 && id seaweed >/dev/null 2>&1; then
  chown -R seaweed:seaweed "$DATA_DIR" "$CONFIG_DIR"
  RUN_AS="su-exec seaweed"
fi

exec $RUN_AS weed server \
  -dir="$DATA_DIR" \
  -ip="${SEAWEEDFS_ADVERTISE_IP:-gz-seaweedfs}" \
  -ip.bind=0.0.0.0 \
  -master.volumeSizeLimitMB="${SEAWEEDFS_VOLUME_SIZE_MB:-1024}" \
  -volume.max=0 \
  -volume.preStopSeconds=3 \
  -master.telemetry=false \
  -s3 \
  -s3.port=8333 \
  -s3.config="$CONFIG_DIR/s3.json"
