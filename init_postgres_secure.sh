
#!/usr/bin/env bash

# ============================================================
# SQL SECURITY LAB
# F3 - INICIALIZACION DE USUARIOS POSTGRESQL
#
# Crea la cuenta de aplicacion con privilegios minimos.
# La credencial se obtiene desde un Docker Secret.
# ============================================================

(
    set -Eeuo pipefail

    # --------------------------------------------------------
    # 1. LECTURA Y VALIDACION DEL SECRETO
    # --------------------------------------------------------

    SECRET_FILE="/run/secrets/postgres_app"

    if [[ ! -r "$SECRET_FILE" ]]; then
        echo "ERROR: no se puede leer el secreto de PostgreSQL." >&2
        exit 1
    fi

    if ! APP_PASSWORD="$(tr -d '\r\n' < "$SECRET_FILE")"; then
        echo "ERROR: no se pudo leer el secreto de PostgreSQL." >&2
        exit 1
    fi

    # Se esperan 256 bits aleatorios representados por 64
    # caracteres hexadecimales generados fuera del contenedor.
    if [[ ! "$APP_PASSWORD" =~ ^[a-fA-F0-9]{64}$ ]]; then
        echo "ERROR: formato no valido del secreto de aplicacion." >&2
        exit 1
    fi

    export APP_PASSWORD

    # --------------------------------------------------------
    # 2. CREACION DE LA CUENTA DE APLICACION
    # --------------------------------------------------------

    # El volumen se inicializa desde cero. Si appuser ya existe,
    # se aborta en lugar de reutilizar una cuenta desconocida.
    if psql \
        --no-psqlrc \
        --username "${POSTGRES_USER:-postgres}" \
        --dbname "${POSTGRES_DB:-postgres}" \
        --set=ON_ERROR_STOP=1 <<'SQL'

\getenv app_password APP_PASSWORD

-- Almacena la contrasena utilizando SCRAM-SHA-256.
SET password_encryption = 'scram-sha-256';

-- Crea una cuenta sin atributos administrativos ni herencia.
SELECT format(
    'CREATE ROLE appuser WITH LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOREPLICATION NOBYPASSRLS PASSWORD %L',
    :'app_password'
)
\gexec

-- ----------------------------------------------------------
-- 3. RESTRICCION DE PRIVILEGIOS GENERALES
-- ----------------------------------------------------------

REVOKE ALL PRIVILEGES ON DATABASE postgres FROM PUBLIC;
REVOKE ALL PRIVILEGES ON SCHEMA public FROM PUBLIC;
REVOKE ALL PRIVILEGES ON TABLE public.usuarios FROM PUBLIC;

-- ----------------------------------------------------------
-- 4. ASIGNACION DE PRIVILEGIOS MINIMOS
-- ----------------------------------------------------------

GRANT CONNECT ON DATABASE postgres TO appuser;
GRANT USAGE ON SCHEMA public TO appuser;

GRANT SELECT, INSERT
ON TABLE public.usuarios
TO appuser;

-- La secuencia de identidad necesita permiso USAGE para INSERT.
SELECT format(
    'GRANT USAGE ON SEQUENCE %s TO appuser',
    pg_get_serial_sequence('public.usuarios', 'id')
)
\gexec

ALTER ROLE appuser SET search_path = public;

SQL
    then
        echo "Cuenta appuser creada con privilegios minimos."
    else
        PSQL_STATUS=$?
        echo "ERROR: fallo la configuracion de appuser." >&2
        exit "$PSQL_STATUS"
    fi

    # --------------------------------------------------------
    # 5. LIMPIEZA DE LA CREDENCIAL EN EL ENTORNO DEL SCRIPT
    # --------------------------------------------------------

    unset APP_PASSWORD
)
