


#!/usr/bin/env bash

# ============================================================
# SQL SECURITY LAB
# F5 - INICIALIZACION SEGURA DE USUARIOS POSTGRESQL
#
# Preparación e inicialización segura de PostgreSQL
# Creacion o actualizacion de appuser.
# Asignacion de privilegios minimos.
# Gestion de credenciales mediante Docker Secrets.
# ============================================================

# ------------------------------------------------------------
# 1. LECTURA Y VALIDACION DEL SECRETO
# ------------------------------------------------------------

SECRET_FILE="/run/secrets/postgres_app"

if [ ! -r "$SECRET_FILE" ]; then
    echo "ERROR: no se encuentra el secreto de PostgreSQL." >&2
    exit 1
fi

if ! APP_PASSWORD="$(cat "$SECRET_FILE")"; then
    echo "ERROR: no se pudo leer el secreto." >&2
    exit 1
fi

if [ -z "$APP_PASSWORD" ]; then
    echo "ERROR: la contrasena de aplicacion esta vacia." >&2
    exit 1
fi

export APP_PASSWORD

# ------------------------------------------------------------
# 2. CREACION O ACTUALIZACION DE APPUSER
# ------------------------------------------------------------

if psql \
    --username "${POSTGRES_USER:-postgres}" \
    --dbname "${POSTGRES_DB:-postgres}" \
    --set=ON_ERROR_STOP=1 <<'SQL'

\getenv app_password APP_PASSWORD

SELECT format(
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM pg_roles
            WHERE rolname = 'appuser'
        )
        THEN
            'ALTER ROLE appuser WITH LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS PASSWORD %L'
        ELSE
            'CREATE ROLE appuser WITH LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS PASSWORD %L'
    END,
    :'app_password'
)
\gexec

-- ----------------------------------------------------------
-- 3. RESTRICCION DE PRIVILEGIOS PUBLICOS
-- ----------------------------------------------------------

REVOKE ALL PRIVILEGES ON DATABASE postgres FROM PUBLIC;

REVOKE ALL PRIVILEGES ON SCHEMA public FROM PUBLIC;

REVOKE ALL PRIVILEGES ON TABLE public.usuarios FROM PUBLIC;

-- ----------------------------------------------------------
-- 4. PRIVILEGIOS MINIMOS DE APLICACION
-- ----------------------------------------------------------

GRANT CONNECT ON DATABASE postgres TO appuser;

GRANT USAGE ON SCHEMA public TO appuser;

GRANT SELECT, INSERT
ON TABLE public.usuarios
TO appuser;

-- ----------------------------------------------------------
-- 5. EJECUCION DE FUNCIONES CRIPTOGRAFICAS
-- ----------------------------------------------------------

GRANT EXECUTE
ON FUNCTION public.encrypt_email(TEXT)
TO appuser;

GRANT EXECUTE
ON FUNCTION public.decrypt_email(BYTEA)
TO appuser;

GRANT EXECUTE
ON FUNCTION public.email_lookup(TEXT)
TO appuser;

-- ----------------------------------------------------------
-- 6. SECUENCIA DE IDENTIFICADORES
-- ----------------------------------------------------------

SELECT format(
    'GRANT USAGE ON SEQUENCE %s TO appuser',
    pg_get_serial_sequence('public.usuarios', 'id')
)
\gexec

-- ----------------------------------------------------------
-- 7. CONFIGURACION DE LA CUENTA
-- ----------------------------------------------------------

ALTER ROLE appuser SET search_path = public;

SQL

then
    echo "Cuenta appuser creada o actualizada correctamente."
    echo "Privilegios minimos y permisos criptograficos asignados."
else
    PSQL_STATUS=$?
    unset APP_PASSWORD
    echo "ERROR: fallo la configuracion de appuser." >&2
    exit "$PSQL_STATUS"
fi

# ------------------------------------------------------------
# 8. LIMPIEZA DE CREDENCIALES
# ------------------------------------------------------------

unset APP_PASSWORD

# ============================================================
# FIN DE LA INICIALIZACION DE POSTGRESQL
# ============================================================