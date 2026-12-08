
"""
SQL SECURITY LAB
F3 - APLICACION SEGURA

Aplicacion para PostgreSQL y MySQL.

Controles implementados:
- Consultas SQL parametrizadas.
- Credenciales obtenidas mediante Docker Secrets.
- Cuentas de aplicacion con privilegios minimos.
- Validacion de entradas.
- Gestion explicita de transacciones.
- Cierre controlado de conexiones y cursores.
- Errores sin exposicion de informacion interna.

Uso exclusivo en el laboratorio de seguridad.
"""

import os
import re
import sys
from pathlib import Path

import psycopg2
import pymysql


# ============================================================
# 1. EXCEPCIONES Y CONFIGURACION
# ============================================================

class ConfigurationError(Exception):
    """Error en la configuracion de la aplicacion."""


class InputValidationError(Exception):
    """Error en la validacion de los datos introducidos."""


def get_required_env(variable):
    """
    Obtiene una variable de entorno obligatoria.
    No se establecen credenciales por defecto.
    """
    value = os.environ.get(variable)

    if not value:
        raise ConfigurationError(
            f"Falta la configuracion requerida: {variable}"
        )

    return value


def get_port(variable):
    """Valida el puerto configurado para cada motor."""
    try:
        port = int(get_required_env(variable))
    except ValueError as error:
        raise ConfigurationError(
            f"Puerto no valido en {variable}."
        ) from error

    if not 1 <= port <= 65535:
        raise ConfigurationError(
            f"Puerto fuera de rango en {variable}."
        )

    return port


def read_secret(variable):
    """
    Lee una credencial desde un archivo Docker Secret.

    La contrasena no se almacena en el codigo ni se
    incorpora a los argumentos de ejecucion.
    """
    secret_path = Path(get_required_env(variable))

    try:
        password = secret_path.read_text(
            encoding="utf-8"
        ).rstrip("\r\n")
    except OSError as error:
        raise ConfigurationError(
            f"No se pudo leer el secreto configurado en {variable}."
        ) from error

    if not password:
        raise ConfigurationError(
            f"El secreto configurado en {variable} esta vacio."
        )

    return password


# ============================================================
# 2. VALIDACION DE ENTRADAS
# ============================================================

def validate_name(nombre):
    """
    Comprueba que el nombre cumple las restricciones
    de la columna nombre.

    Se permiten caracteres especiales y comillas:
    la proteccion frente a SQL Injection corresponde
    a la parametrizacion de las consultas.
    """
    if not nombre:
        raise InputValidationError(
            "El nombre no puede estar vacio."
        )

    if len(nombre) > 100:
        raise InputValidationError(
            "El nombre supera los 100 caracteres permitidos."
        )

    if "\x00" in nombre:
        raise InputValidationError(
            "El nombre contiene caracteres no permitidos."
        )

    return nombre


def validate_email(email):
    """Valida el formato y la longitud del correo electronico."""
    if not email or len(email) > 254:
        raise InputValidationError(
            "El correo no puede estar vacio ni superar 254 caracteres."
        )

    pattern = r"[^@\s]+@[^@\s]+\.[^@\s]+"

    if not re.fullmatch(pattern, email):
        raise InputValidationError(
            "El formato del correo electronico no es valido."
        )

    return email


# ============================================================
# 3. CONEXIONES A LAS BASES DE DATOS
# ============================================================

def connect_database(engine):
    """
    Establece la conexion utilizando las credenciales
    suministradas mediante Docker Secrets.

    Cada motor utiliza una cuenta especifica de aplicacion.
    """

    if engine == "postgres":

        return psycopg2.connect(
            host=get_required_env("PG_HOST"),
            port=get_port("PG_PORT"),
            dbname=get_required_env("PG_DATABASE"),
            user=get_required_env("PG_USER"),
            password=read_secret("PG_PASSWORD_FILE"),
            connect_timeout=5,
            application_name="sql-security-lab-secure"
        )

    if engine == "mysql":

        return pymysql.connect(
            host=get_required_env("MYSQL_HOST"),
            port=get_port("MYSQL_PORT"),
            user=get_required_env("MYSQL_USER"),
            password=read_secret("MYSQL_PASSWORD_FILE"),
            database=get_required_env("MYSQL_DATABASE"),
            charset="utf8mb4",
            autocommit=False,
            connect_timeout=5,
            read_timeout=10,
            write_timeout=10
        )

    raise ConfigurationError(
        "Motor de base de datos no valido."
    )


# ============================================================
# 4. CONSULTA SELECT PARAMETRIZADA
# ============================================================

def select_users(cursor, engine):
    """
    Recupera usuarios mediante una consulta parametrizada.

    El valor introducido se transmite como parametro separado
    y nunca se concatena directamente a la sentencia SQL.
    """

    nombre = validate_name(
        input("Nombre a buscar: ").strip()
    )

    if engine == "postgres":
        query = (
        "SELECT id, nombre, "
        "public.decrypt_email(email_enc) AS email "
        "FROM public.usuarios "
        "WHERE nombre = %s "
        "ORDER BY id"
        )
    else:
        query = (
            "SELECT id, nombre, email "
            "FROM tienda.usuarios "
            "WHERE nombre = %s "
            "ORDER BY id"
        )

    print("\n[CONSULTA PARAMETRIZADA]")
    print(query)

    # La entrada se transmite separadamente de la consulta.
    cursor.execute(query, (nombre,))

    results = cursor.fetchall()

    print("\n[RESULTADOS]")

    for row in results:
        print(row)

    print(f"\nRegistros encontrados: {len(results)}")


# ============================================================
# 5. CONSULTA INSERT PARAMETRIZADA
# ============================================================


def insert_user(cursor, engine):
    """
    Inserta un usuario mediante parametros independientes.

    Los valores de entrada no modifican la estructura SQL.
    """

    nombre = validate_name(
        input("Nombre: ").strip()
    )

    email = validate_email(
        input("Email: ").strip()
    )

    if engine == "postgres":
        query = (
            "INSERT INTO public.usuarios "
            "(nombre, email_enc, email_lookup) "
            "VALUES (%s, public.encrypt_email(%s), "
            "public.email_lookup(%s))"
        )
    else:
        query = (
            "INSERT INTO tienda.usuarios (nombre, email) "
            "VALUES (%s, %s)"
        )

    print("\n[CONSULTA PARAMETRIZADA]")
    print(query)

    # Los datos se envian separados de la sentencia SQL.
    if engine == "postgres":
        cursor.execute(query, (nombre, email, email))
    else:
        cursor.execute(query, (nombre, email))

    inserted = cursor.rowcount

    # Se recupera el registro mediante su identificador unico.
    if engine == "postgres":
        select_query = (
            "SELECT id, nombre, "
            "public.decrypt_email(email_enc) AS email "
            "FROM public.usuarios "
            "WHERE email_lookup = public.email_lookup(%s)"
        )
    else:
        select_query = (
            "SELECT id, nombre, email "
            "FROM tienda.usuarios "
            "WHERE email = %s"
        )

    cursor.execute(select_query, (email,))
    result = cursor.fetchone()

    print("\n[RESULTADO]")
    print(f"Registros insertados: {inserted}")

    if result:
        print("\n[REGISTRO INSERTADO]")
        print(result)


# ============================================================
# 6. FUNCION PRINCIPAL
# ============================================================

def main():

    print("===================================")
    print(" SQL SECURITY LAB - F3 SECURE")
    print(" APLICACION CON CONSULTAS SEGURAS")
    print("===================================")

    print("\nSelecciona el motor:")
    print("1. PostgreSQL")
    print("2. MySQL")

    engine_option = input("\nOpcion: ").strip()

    engines = {
        "1": "postgres",
        "2": "mysql"
    }

    engine = engines.get(engine_option)

    if not engine:
        print("Opcion no valida.")
        return 1

    connection = None

    try:

        # Establecimiento de la conexion.
        connection = connect_database(engine)

        print(f"\nConectado a {engine.upper()}.")

        print("\nSelecciona la operacion:")
        print("1. SELECT - Consultar usuarios")
        print("2. INSERT - Insertar usuario")

        operation = input("\nOpcion: ").strip()

        with connection.cursor() as cursor:

            if operation == "1":
                select_users(cursor, engine)

            elif operation == "2":
                insert_user(cursor, engine)

            else:
                print("Operacion no valida.")
                connection.rollback()
                return 1

        # Confirma la transaccion cuando la operacion
        # se ha completado correctamente.
        connection.commit()

        return 0

    except InputValidationError as error:

        if connection is not None:
            connection.rollback()

        print(f"\n[ENTRADA NO VALIDA] {error}")
        return 1

    except ConfigurationError as error:

        if connection is not None:
            connection.rollback()

        print(f"\n[ERROR DE CONFIGURACION] {error}")
        return 1

    except (psycopg2.Error, pymysql.MySQLError):

        if connection is not None:
            connection.rollback()

        # No se muestran detalles internos del motor
        # ni informacion sensible al usuario.
        print(
            "\n[ERROR] No se pudo completar la operacion SQL."
        )
        return 1

    except OSError:

        if connection is not None:
            connection.rollback()

        print(
            "\n[ERROR] No se pudo acceder a un recurso necesario."
        )
        return 1

    finally:

        # Libera siempre la conexion, incluso si se produce
        # una excepcion durante la ejecucion.
        if connection is not None:
            connection.close()


# ============================================================
# 7. PUNTO DE ENTRADA
# ============================================================

if __name__ == "__main__":
    sys.exit(main())
