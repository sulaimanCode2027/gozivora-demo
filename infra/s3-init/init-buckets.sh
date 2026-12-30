#!/bin/sh
# One-shot job: create buckets (idempotent) and apply CORS so browsers on the
# app domains can upload with presigned URLs. Runs with the ADMIN identity.
set -eu

: "${S3_ENDPOINT:?}" "${S3_BUCKETS:?}" "${S3_CORS_ORIGINS:?}"
export AWS_ACCESS_KEY_ID="${S3_ADMIN_ACCESS_KEY:?}"
export AWS_SECRET_ACCESS_KEY="${S3_ADMIN_SECRET_KEY:?}"
export AWS_DEFAULT_REGION="${AWS_DEFAULT_REGION:-us-east-1}"
s3api() { aws --endpoint-url "$S3_ENDPOINT" s3api "$@"; }

# "https://a,https://b" -> "\"https://a\",\"https://b\""
origins=$(printf '%s' "$S3_CORS_ORIGINS" | sed 's/[[:space:]]//g; s/,/","/g; s/^/"/; s/$/"/')
cors=$(cat <<JSON
{"CORSRules":[{"AllowedOrigins":[$origins],
  "AllowedMethods":["GET","HEAD","PUT","POST"],
  "AllowedHeaders":["*"],
  "ExposeHeaders":["ETag"],
  "MaxAgeSeconds":3600}]}
JSON
)

for b in $S3_BUCKETS; do
  if s3api head-bucket --bucket "$b" >/dev/null 2>&1; then
    echo "bucket $b: exists"
  else
    s3api create-bucket --bucket "$b" >/dev/null
    echo "bucket $b: created"
  fi
  s3api put-bucket-cors --bucket "$b" --cors-configuration "$cors"
done
# Marker object read by healthcheck.sh (public bucket, tiny, harmless)
printf ok | aws --endpoint-url "$S3_ENDPOINT" s3 cp - "s3://${S3_HEALTH_BUCKET:-store-logos}/.healthcheck" --quiet
echo "S3 buckets initialised."
