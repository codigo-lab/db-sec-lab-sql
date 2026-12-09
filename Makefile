
# ============================================================
# SQL SECURITY LAB
# Makefile - Automatizacion y gestion del laboratorio
#
# Centraliza las operaciones de despliegue, ejecucion,
# comprobacion y diagnostico de los entornos SQL.
#
# Entornos:
#   F0 - Baseline deliberadamente vulnerable
#   F3 - Entorno seguro y bastionado
#
# Requisitos:
#   - GNU Make
#   - Docker Desktop
#   - Docker Compose v2
#
# Uso exclusivo en laboratorio local controlado.
# ============================================================

.DEFAULT_GOAL := help

# ------------------------------------------------------------
# CONFIGURACION DE LOS ENTORNOS
# ------------------------------------------------------------

COMPOSE_SECURE := docker compose -f docker-compose.yml
COMPOSE_BASELINE := docker compose -f compose.baseline.yml

# ------------------------------------------------------------
# OBJETIVOS DISPONIBLES
# ------------------------------------------------------------

.PHONY: help check check-tools check-config status \
        secure-build secure-up secure-down secure-status \
        secure-check secure-logs secure-logs-follow secure-app \
        baseline-build baseline-up baseline-down baseline-status \
        baseline-check baseline-logs baseline-logs-follow baseline-app

# ============================================================
# 1. AYUDA GENERAL
# ============================================================

help:
	@echo.
	@echo ====================================================
	@echo SQL SECURITY LAB - COMANDOS DISPONIBLES
	@echo ====================================================
	@echo.
	@echo VERIFICACION GENERAL:
	@echo   make check-tools       Comprueba herramientas instaladas
	@echo   make check-config      Valida archivos Docker Compose
	@echo   make check             Ejecuta verificaciones generales
	@echo   make status            Muestra ambos entornos
	@echo.
	@echo ENTORNO SEGURO - F3:
	@echo   make secure-build      Construye la aplicacion segura
	@echo   make secure-up         Inicia las bases de datos
	@echo   make secure-down       Detiene el entorno
	@echo   make secure-status     Consulta el estado
	@echo   make secure-check      Comprueba disponibilidad SQL
	@echo   make secure-logs       Consulta los ultimos registros
	@echo   make secure-logs-follow Sigue los registros en directo
	@echo   make secure-app        Ejecuta SELECT e INSERT seguros
	@echo.
	@echo ENTORNO VULNERABLE - F0:
	@echo   make baseline-build    Construye la aplicacion vulnerable
	@echo   make baseline-up       Inicia las bases de datos
	@echo   make baseline-down     Detiene el entorno
	@echo   make baseline-status   Consulta el estado
	@echo   make baseline-check    Comprueba disponibilidad SQL
	@echo   make baseline-logs     Consulta los ultimos registros
	@echo   make baseline-logs-follow Sigue los registros en directo
	@echo   make baseline-app      Ejecuta SELECT e INSERT baseline
	@echo.
	@echo ====================================================

# ============================================================
# 2. VERIFICACIONES GENERALES
# ============================================================

# Comprueba la disponibilidad de Docker y Compose.
check-tools:
	docker --version
	docker compose version

# Valida la sintaxis y configuracion de ambos despliegues.
check-config:
	$(COMPOSE_SECURE) config --quiet
	$(COMPOSE_BASELINE) config --quiet
	@echo Configuraciones Docker Compose validas.

# Agrupa las comprobaciones generales.
check: check-tools check-config

# Muestra el estado de los dos entornos.
status:
	@echo.
	@echo === ENTORNO SEGURO ===
	$(COMPOSE_SECURE) ps
	@echo.
	@echo === ENTORNO BASELINE ===
	$(COMPOSE_BASELINE) ps

# ============================================================
# 3. ENTORNO SEGURO - F3
# ============================================================

# Construye la imagen de la aplicacion segura.
secure-build:
	$(COMPOSE_SECURE) build app

# Inicia PostgreSQL y MySQL.
secure-up:
	$(COMPOSE_SECURE) up -d postgres mysql

# Detiene los servicios sin eliminar los volumenes persistentes.
secure-down:
	$(COMPOSE_SECURE) down

# Consulta el estado de los servicios.
secure-status:
	$(COMPOSE_SECURE) ps

# Comprueba la disponibilidad de ambos motores.
secure-check:
	$(COMPOSE_SECURE) exec -T postgres pg_isready -U postgres -d postgres
	@echo PostgreSQL responde correctamente.
	$(COMPOSE_SECURE) exec -T mysql mysqladmin ping -h 127.0.0.1 --silent
	@echo MySQL responde correctamente.

# Consulta los ultimos 100 registros.
secure-logs:
	$(COMPOSE_SECURE) logs --tail=100 postgres mysql

# Sigue los registros en tiempo real.
secure-logs-follow:
	$(COMPOSE_SECURE) logs --follow --tail=100 postgres mysql

# Construye, si es necesario, y ejecuta la aplicacion segura.
# Permite seleccionar motor y operacion desde el menu interactivo.
secure-app:
	$(COMPOSE_SECURE) --profile interactive run --build --rm app

# ============================================================
# 4. ENTORNO VULNERABLE - F0
# ============================================================

# Construye la imagen de la aplicacion baseline.
baseline-build:
	$(COMPOSE_BASELINE) build app

# Inicia PostgreSQL y MySQL.
baseline-up:
	$(COMPOSE_BASELINE) up -d postgres mysql

# Detiene los servicios sin eliminar los volumenes persistentes.
baseline-down:
	$(COMPOSE_BASELINE) down

# Consulta el estado de los servicios.
baseline-status:
	$(COMPOSE_BASELINE) ps

# Comprueba la disponibilidad de ambos motores.
baseline-check:
	$(COMPOSE_BASELINE) exec -T postgres pg_isready -U postgres -d postgres
	@echo PostgreSQL responde correctamente.
	$(COMPOSE_BASELINE) exec -T mysql mysqladmin ping -h 127.0.0.1 -uroot --silent
	@echo MySQL responde correctamente.

# Consulta los ultimos 100 registros.
baseline-logs:
	$(COMPOSE_BASELINE) logs --tail=100 postgres mysql

# Sigue los registros en tiempo real.
baseline-logs-follow:
	$(COMPOSE_BASELINE) logs --follow --tail=100 postgres mysql

# Construye, si es necesario, y ejecuta la aplicacion vulnerable.
baseline-app:
	$(COMPOSE_BASELINE) --profile interactive run --build --rm app

# ============================================================
# FIN DEL MAKEFILE
# ============================================================