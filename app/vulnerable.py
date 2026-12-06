
"""
SQL SECURITY LAB
F0 - BASELINE VULNERABLE

Uso exclusivo en laboratorio local controlado.
Las consultas SQL utilizan concatenación deliberadamente
insegura para demostrar SQL Injection.
"""

import psycopg2
import pymysql


def connect_database(engine):
    if engine == "postgres":
        connection = psycopg2.connect(
            host="postgres",
            dbname="postgres",
            user="postgres"
        )
        connection.autocommit = True
        return connection

    if engine == "mysql":
        return pymysql.connect(
            host="mysql",
            user="root",
            password="",
            database="tienda",
            charset="utf8mb4",
            autocommit=True
        )

    raise ValueError("Motor de base de datos no valido")


def select_users(cursor):
    nombre = input("Nombre a buscar: ")

    # VULNERABLE: concatenacion directa de entrada
    query = (
        "SELECT id, nombre, email "
        "FROM usuarios "
        f"WHERE nombre = '{nombre}'"
    )

    print("\n[SQL EJECUTADO]")
    print(query)

    cursor.execute(query)

    results = cursor.fetchall()

    print("\n[RESULTADOS]")
    for row in results:
        print(row)

    print(f"\nRegistros encontrados: {len(results)}")


def insert_user(cursor):
    nombre = input("Nombre: ")
    email = input("Email: ")

    # VULNERABLE: concatenacion directa de entrada
    query = (
        "INSERT INTO usuarios (nombre, email) "
        f"VALUES ('{nombre}', '{email}')"
    )

    print("\n[SQL EJECUTADO]")
    print(query)

    cursor.execute(query)

    print("\n[RESULTADO]")
    print(f"Registros insertados: {cursor.rowcount}")


def main():
    print("===================================")
    print(" SQL SECURITY LAB - F0 BASELINE")
    print(" APLICACION DELIBERADAMENTE VULNERABLE")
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
        return

    connection = None
    cursor = None

    try:
        connection = connect_database(engine)
        cursor = connection.cursor()

        print(f"\nConectado a {engine.upper()}.")

        print("\nSelecciona la operacion:")
        print("1. SELECT - Consultar usuarios")
        print("2. INSERT - Insertar usuario")

        operation = input("\nOpcion: ").strip()

        if operation == "1":
            select_users(cursor)
        elif operation == "2":
            insert_user(cursor)
        else:
            print("Operacion no valida.")

    except Exception as error:
        print(f"\n[ERROR SQL] {error}")

    finally:
        if cursor is not None:
            cursor.close()

        if connection is not None:
            connection.close()


if __name__ == "__main__":
    main()
