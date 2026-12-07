# Multi-stage build for the catalog service.
# CI builds this image, scans it with Trivy, and pushes it to GHCR.
# A Jib profile is intentionally not the default: the Dockerfile is the
# reviewed, reproducible build. Jib or a Cloud Native Buildpack can replace
# this file without changing the GitOps contract (repository + tag).

FROM eclipse-temurin:17-jdk-jammy AS build
WORKDIR /src
COPY .mvn/ .mvn/
COPY mvnw pom.xml ./
COPY src ./src
RUN chmod +x mvnw && ./mvnw -B -DskipTests package

FROM eclipse-temurin:17-jre-jammy
RUN groupadd --system --gid 1001 app \
    && useradd --system --uid 1001 --gid 1001 --home-dir /app --shell /usr/sbin/nologin app
WORKDIR /app
COPY --from=build /src/target/catalog-service.jar /app/app.jar
USER 1001
EXPOSE 8080
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=75.0", "-Djava.security.egd=file:/dev/urandom", "-jar", "/app/app.jar"]
