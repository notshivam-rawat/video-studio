FROM maven:3.9-eclipse-temurin-21 AS build
WORKDIR /build
COPY pom.xml .
COPY src ./src
RUN mvn -B -DskipTests package

FROM eclipse-temurin:21-jre-alpine
RUN apk upgrade --no-cache
WORKDIR /app
COPY --from=build /build/target/*.jar /app/studio.jar
USER 10001:10001
ENTRYPOINT ["java", "-jar", "/app/studio.jar"]