FROM postgis/postgis:16-3.4
# Creates the separate Keycloak database on the first start
COPY --chmod=755 10-keycloak-db.sh /docker-entrypoint-initdb.d/10-keycloak-db.sh
