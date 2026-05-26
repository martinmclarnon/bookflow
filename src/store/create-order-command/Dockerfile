# Step 1: Use a Gradle image to build the application
FROM gradle:8.0-jdk17 AS builder

# Set the working directory in the container
WORKDIR /app

# Copy the Gradle configuration and source code
COPY build.gradle.kts settings.gradle.kts gradlew /app/
COPY gradle /app/gradle
COPY src /app/src

RUN gradle execute-bdd-tests --info --no-daemon

# Build the application
RUN gradle clean build --no-daemon

# Step 2: Use a minimal JDK image to run the application
FROM eclipse-temurin:17-jre-jammy

WORKDIR /app

# OpenTelemetry Java agent — auto-instruments Spring Boot, Kafka client, JDBC, Mongo.
# Activated via JAVA_TOOL_OPTIONS=-javaagent:/opentelemetry-javaagent.jar in compose.
# Pinned version: agent 2.10.0 (Jan 2025), supports OTLP HTTP/protobuf to otel-lgtm.
ADD https://repo1.maven.org/maven2/io/opentelemetry/javaagent/opentelemetry-javaagent/2.10.0/opentelemetry-javaagent-2.10.0.jar /opentelemetry-javaagent.jar

COPY --from=builder /app/build/libs/*.jar /app/app.jar

# Expose port 8080 to the outside world
EXPOSE 8080

# Run the Spring Boot application
ENTRYPOINT ["java", "-jar", "/app/app.jar"]