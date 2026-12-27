# Maven has already produced the JAR in Jenkins. Keep the runtime image small
# and avoid building the application a second time inside Docker.
FROM eclipse-temurin:17-jre

WORKDIR /app

RUN mkdir -p /app /tmp \
    && chown -R 1000:1000 /app /tmp

COPY target/my-app-1.0-SNAPSHOT.jar /app/app.jar

USER 1000:1000

ENTRYPOINT ["java", "-jar", "/app/app.jar"]
