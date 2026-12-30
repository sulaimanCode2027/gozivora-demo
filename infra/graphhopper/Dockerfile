# Routing. The road graph is built once in GitHub Actions and baked into the image.
FROM eclipse-temurin:21-jre AS build
WORKDIR /gh
ADD https://github.com/graphhopper/graphhopper/releases/download/11.0/graphhopper-web-11.0.jar graphhopper.jar
COPY config.yml .
COPY data/all-cities.osm.pbf data/
RUN java -Xmx2g -jar graphhopper.jar import config.yml && rm -rf data

FROM eclipse-temurin:21-jre
WORKDIR /gh
COPY --from=build /gh /gh
EXPOSE 8989
CMD ["java", "-Xmx768m", "-jar", "graphhopper.jar", "server", "config.yml"]
