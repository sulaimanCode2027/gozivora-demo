#!/bin/bash
# Creates a dedicated database and role for Keycloak, separate from the app DB.
# Runs automatically only when the pg_data volume is empty (first init).
set -euo pipefail

psql -v ON_ERROR_STOP=1 \
     --username "$POSTGRES_USER" \
     --dbname "$POSTGRES_DB" \
     -v kc_db="$KEYCLOAK_DB" \
     -v kc_user="$KEYCLOAK_DB_USER" \
     -v kc_pass="$KEYCLOAK_DB_PASSWORD" <<'EOSQL'
CREATE ROLE :"kc_user" LOGIN PASSWORD :'kc_pass';
CREATE DATABASE :"kc_db" OWNER :"kc_user";
EOSQL
