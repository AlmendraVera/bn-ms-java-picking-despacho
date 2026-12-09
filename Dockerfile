# ---------- Etapa 1: compilar y probar ----------
FROM maven:3.9-eclipse-temurin-17 AS build
WORKDIR /app

# Primero solo el pom: la capa de dependencias se reutiliza mientras el pom no cambie
COPY pom.xml .
RUN mvn -B dependency:go-offline

COPY src ./src
RUN mvn -B clean verify

# ---------- Etapa 2: imagen final liviana (solo JRE) ----------
FROM eclipse-temurin:17-jre
WORKDIR /app

# Usuario sin privilegios: el servicio no corre como root
RUN groupadd --system bn && useradd --system --gid bn --no-create-home bn

COPY --from=build /app/target/bn-ms-java-*.jar app.jar
USER bn

EXPOSE PUERTO

# Marca el contenedor como "healthy" cuando el puerto responde (Swarm lo usa para reemplazar réplicas caídas)
HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=3 \
  CMD bash -c 'exec 3<>/dev/tcp/127.0.0.1/PUERTO' || exit 1

ENTRYPOINT ["java", "-XX:MaxRAMPercentage=75", "-jar", "app.jar"]