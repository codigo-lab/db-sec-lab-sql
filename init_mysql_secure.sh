


#!/usr/bin/env bash

# ============================================================
# SQL SECURITY LAB
# F3 - INICIALIZACION SEGURA DE USUARIOS MYSQL
#
# Preparación e inicialización segura de MySQL
# Crea la cuenta de aplicacion con privilegios minimos.
# Las credenciales se obtienen mediante Docker Secrets.
# ============================================================

(
    set -Eeuo pipefail

    # --------------------------------------------------------
    # 1. LECTURA DE SECRETOS
    # --------------------------------------------------------

    readonly ROOT_SECRET="/run/secrets/mysql_root"
    readonly APP_SECRET="/run/secrets/mysql_app"

    for SECRET_FILE in "$ROOT_SECRET" "$APP_SECRET"; do
        if [[ ! -r "$SECRET_FILE" ]]; then
            echo "ERROR: no se puede leer un secreto requerido." >&2
            exit 1
        fi
    done

    ROOT_PASSWORD="$(tr -d '\r\n' < "$ROOT_SECRET")"
    APP_PASSWORD="$(tr -d '\r\n' < "$APP_SECRET")"

    # Los secretos deben contener 256 bits aleatorios
    # representados mediante 64 caracteres hexadecimales.
    if [[ ! "$ROOT_PASSWORD" =~ ^[a-fA-F0-9]{64}$ ]]; then
        echo "ERROR: formato no valido del secreto administrativo." >&2
        exit 1
    fi

    if [[ ! "$APP_PASSWORD" =~ ^[a-fA-F0-9]{64}$ ]]; then
        echo "ERROR: formato no valido del secreto de aplicacion." >&2
        exit 1
    fi

    # --------------------------------------------------------
    # 2. CREACION DE LA CUENTA DE APLICACION
    # --------------------------------------------------------

    # Se utiliza process substitution para suministrar
    # la credencial administrativa al cliente MySQL.
    # No se crean archivos temporales con contrasenas.

    if mysql \
        --defaults-extra-file=<(printf \
            '[client]\nuser=root\npassword=%s\nprotocol=socket\nsocket=/var/run/mysqld/mysqld.sock\n' \
            "$ROOT_PASSWORD") \
        --batch \
        --show-warnings \
        <<SQL

-- Crea una cuenta nueva con autenticacion moderna.
-- Si ya existe, la inicializacion falla deliberadamente.
CREATE USER 'app'@'%'
IDENTIFIED WITH caching_sha2_password
BY '${APP_PASSWORD}';

-- Concede exclusivamente los permisos necesarios
-- para las operaciones SELECT e INSERT de la aplicacion.
GRANT SELECT, INSERT
ON tienda.usuarios
TO 'app'@'%';

SQL
    then
        echo "Cuenta app creada con privilegios minimos."
    else
        echo "ERROR: no se pudo crear la cuenta de aplicacion." >&2
        exit 1
    fi

    # --------------------------------------------------------
    # 3. LIMPIEZA DE CREDENCIALES
    # --------------------------------------------------------

    unset ROOT_PASSWORD APP_PASSWORD

)



