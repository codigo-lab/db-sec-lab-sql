

\# SQL SECURITY LAB

\## Hardening de bases de datos relacionales con Python



Laboratorio académico de ciberseguridad orientado al análisis,

explotación controlada y bastionado de PostgreSQL y MySQL

mediante Python y Docker Compose.



El proyecto permite comparar dos entornos independientes:

uno deliberadamente vulnerable y otro diseñado siguiendo

principios de desarrollo seguro y mínimo privilegio.



> \*\*Advertencia:\*\* El entorno baseline contiene vulnerabilidades

> intencionadas. Su uso está limitado a laboratorios locales

> controlados y con fines exclusivamente educativos.



\## 1. Arquitectura del proyecto



\### 1.1. Entorno vulnerable (Baseline)



Configurado mediante `compose.baseline.yml`.



\- PostgreSQL 15 con autenticación `trust`.

\- MySQL 8 con cuenta administrativa sin contraseña.

\- Aplicación `vulnerable.py` con concatenación directa de SQL.

\- Puertos publicados exclusivamente en `127.0.0.1`.

\- Red y volúmenes Docker independientes.



Este entorno permite reproducir vulnerabilidades de

SQL Injection y accesos sin credenciales.



\### 1.2. Entorno seguro (Hardening)



Definido en `docker-compose.yml` y actualmente en preparación.



\- Consultas parametrizadas mediante `seguro.py`.

\- Autenticación mediante contraseñas robustas.

\- Cuentas de aplicación con privilegios mínimos.

\- Credenciales gestionadas mediante archivos de secretos.

\- Redes internas y volúmenes independientes.

\- Bases de datos sin puertos publicados.

\- Aplicación Python ejecutada sin privilegios administrativos.



Ambos entornos permanecen separados para permitir

pruebas comparativas y conservar el baseline original.







\## 2. Requisitos del entorno



El laboratorio se desarrolla sobre Windows utilizando:



\- Docker Desktop y Docker Compose v2.

\- PowerShell para la ejecución de comandos.

\- Python 3.11, ejecutado dentro de contenedores.

\- PostgreSQL 15 y MySQL 8.

\- Git para el control de versiones.



No es necesario instalar Python ni los motores de bases

de datos directamente en el equipo anfitrión.







\## 3. Estructura del repositorio



```text

db-sec-lab-sql/

├── compose.baseline.yml

├── docker-compose.yml

├── init\_postgres.sql

├── init\_mysql.sql

├── init\_postgres\_secure.sql

├── init\_postgres\_secure.sh

├── init\_mysql\_secure.sql

├── init\_mysql\_secure.sh

├── app/

│   ├── Dockerfile

│   ├── Dockerfile.secure

│   ├── vulnerable.py

│   ├── seguro.py

│   ├── requirements.txt

│   └── requirements.secure.txt

├── secrets/

├── .gitignore

└── README.md

```



La carpeta `secrets/` contiene las credenciales locales y

está excluida del control de versiones mediante `.gitignore`.



Los entornos baseline y seguro utilizan configuraciones,

redes y volúmenes independientes.







\## 4. Ejecución del entorno vulnerable (F0)



El entorno baseline conserva la configuración vulnerable

original para permitir la reproducción de las pruebas

de seguridad realizadas durante el laboratorio.



\*\*Importante:\*\* Este entorno debe utilizarse únicamente

en un equipo local y con fines educativos.



\### 4.1. Iniciar las bases de datos



Desde la raíz del repositorio:



```powershell

docker compose -f compose.baseline.yml up -d postgres mysql

```



Comprobar el estado de los contenedores:



```powershell

docker compose -f compose.baseline.yml ps

```



\### 4.2. Ejecutar la aplicación Python



```powershell

docker compose -f compose.baseline.yml --profile interactive run --rm app

```



La aplicación permite ejecutar operaciones SQL sobre

PostgreSQL y MySQL mediante un menú interactivo.



Las consultas del baseline utilizan concatenación directa

de entradas, una práctica deliberadamente insegura

incluida para demostrar ataques SQL Injection.



\### 4.3. Detener el entorno



```powershell

docker compose -f compose.baseline.yml down

```



Este comando detiene y elimina los contenedores y las

redes del entorno, pero conserva los volúmenes de datos.









\## 5. Evaluación de seguridad (F1 y F2)



Las pruebas se realizaron exclusivamente sobre el entorno

baseline, utilizando PostgreSQL 15 y MySQL 8.



\### 5.1. F1 — Reconocimiento



Se analizaron los siguientes elementos:



\- Puertos publicados y accesibilidad de los servicios.

\- Mecanismos de autenticación.

\- Usuarios y privilegios de las bases de datos.

\- Configuración inicial de registros de actividad.



El objetivo fue identificar las debilidades de seguridad

existentes antes de aplicar medidas de hardening.



\### 5.2. F2 — Explotación controlada



Se comprobó el impacto de las configuraciones vulnerables

mediante las siguientes pruebas:



\- SQL Injection en operaciones SELECT.

\- SQL Injection en operaciones INSERT.

\- Acceso a los motores de base de datos sin contraseña.



Las pruebas se realizaron sobre datos ficticios y dentro

del entorno local controlado.



\### 5.3. Evidencias



Los procedimientos, resultados y capturas de las pruebas

se documentan en el informe académico del laboratorio.



El entorno baseline se mantiene independiente para

permitir la comparación posterior con el entorno seguro.







