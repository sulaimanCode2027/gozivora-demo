# Production Keycloak: theme and realm are baked in, no bind mounts needed.
FROM quay.io/keycloak/keycloak:26.7.2 AS build
ENV KC_DB=postgres KC_HEALTH_ENABLED=true KC_METRICS_ENABLED=true
COPY themes/gozivora /opt/keycloak/themes/gozivora
RUN /opt/keycloak/bin/kc.sh build

FROM quay.io/keycloak/keycloak:26.7.2
COPY --from=build /opt/keycloak/ /opt/keycloak/
COPY realm/ /opt/keycloak/data/import/
ENTRYPOINT ["/opt/keycloak/bin/kc.sh"]
CMD ["start", "--optimized", "--import-realm"]
