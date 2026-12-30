# Address search. The index is built once in GitHub Actions and baked into the image.
FROM eclipse-temurin:21-jre AS build
RUN apt-get update && apt-get install -y --no-install-recommends zstd
WORKDIR /photon
ADD https://github.com/komoot/photon/releases/download/1.3.0/photon-1.3.0.jar photon.jar
COPY data/all-cities.jsonl.zst /tmp/data.zst
RUN zstd -dc --long=27 /tmp/data.zst | java -Xmx2g -jar photon.jar import -data-dir /photon -import-file -

FROM eclipse-temurin:21-jre
WORKDIR /photon
COPY --from=build /photon /photon
EXPOSE 2322
CMD ["java", "-Xmx768m", "-jar", "photon.jar", "serve", "-data-dir", "/photon", "-listen-ip", "0.0.0.0"]
