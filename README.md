# SQL Security Lab.

**Laboratorio práctico de seguridad en bases de datos relacionales, pruebas de inyección SQL y bastionado de bases de datos.**

SQL Security Lab es un proyecto educativo desarrollado con **Python, PostgreSQL, MySQL y Docker Compose**. Proporciona dos entornos aislados para reproducir de forma controlada prácticas inseguras, compararlas con implementaciones reforzadas y respaldar las pruebas con evidencias observables.

> \[!WARNING]
> El entorno Baseline contiene vulnerabilidades intencionadas. Utilízalo únicamente en un equipo local, con datos ficticios y dentro de un laboratorio controlado. No lo expongas a Internet ni lo conectes a sistemas o datos que no sean de tu propiedad.

\---

## Descripción general

El laboratorio se organiza en dos configuraciones independientes:

|Entorno|Objetivo|Aplicación principal|
|-|-|-|
|**Baseline**|Reproducir configuraciones inseguras y demostrar sus consecuencias.|`app/vulnerable.py`|
|**Secure**|Aplicar y verificar controles de seguridad.|`app/seguro.py`|

Ambos entornos utilizan configuraciones de Compose, redes y volúmenes de datos independientes. Esta separación permite conservar el entorno vulnerable original mientras el entorno seguro evoluciona por separado.

El proyecto se centra en controles de seguridad prácticos, no en ofrecer una plataforma lista para producción. Su finalidad es hacer visible y verificable el comportamiento de cada medida.

## Funcionalidades

### Baseline: entorno deliberadamente vulnerable

El entorno Baseline permite demostrar las consecuencias de una configuración insegura de las bases de datos:

* PostgreSQL 15 configurado con autenticación permisiva `trust`.
* MySQL 8 configurado con una cuenta administrativa sin contraseña.
* Sentencias SQL construidas mediante concatenación directa de cadenas en `app/vulnerable.py`.
* Puertos de las bases de datos publicados únicamente en el equipo local.
* Redes y volúmenes Docker independientes.

Se utiliza para realizar pruebas controladas de inyección SQL sobre operaciones `SELECT` e `INSERT`, así como para analizar los efectos de una autenticación débil y de privilegios excesivos.

### Secure: entorno reforzado

La configuración Secure incorpora controles defensivos en las capas de aplicación y base de datos:

* Consultas SQL parametrizadas en `app/seguro.py`.
* Credenciales específicas para la aplicación, en lugar de utilizar cuentas administrativas de las bases de datos.
* Permisos de mínimo privilegio para la cuenta de aplicación.
* Entrega de credenciales mediante secretos de Docker Compose.
* Red interna para las bases de datos, sin publicar sus puertos en el equipo anfitrión.
* Registro de conexiones y sentencias SQL para su inspección en el laboratorio.
* Imagen de aplicación segura y conjunto de dependencias independientes.

Los entornos Baseline y Secure permanecen separados para poder comparar pruebas equivalentes sin modificar la configuración vulnerable original.

### PostgreSQL: cifrado del correo a nivel de columna

La configuración segura de PostgreSQL utiliza la extensión `pgcrypto` para proteger las direcciones de correo electrónico mediante cifrado a nivel de columna.

* `email\_enc` (`BYTEA`) almacena el correo cifrado.
* `encrypt\_email()` cifra los nuevos correos antes de almacenarlos.
* `decrypt\_email()` devuelve el valor original en las operaciones autorizadas de la aplicación.
* `email\_lookup()` genera un valor HMAC-SHA-256 utilizado para búsquedas por coincidencia exacta y detección de duplicados.
* El secreto criptográfico se monta en el contenedor de PostgreSQL mediante Docker Secrets.
* Las funciones utilizan `SECURITY DEFINER`; la cuenta de aplicación recibe permiso para ejecutarlas, pero no acceso directo al secreto criptográfico.

La estructura segura de la tabla ya no incluye la columna original `email` en texto claro.

**Alcance de esta medida:** el cifrado a nivel de columna protege actualmente la dirección de correo electrónico en PostgreSQL. Los campos `nombre` y `created\_at` permanecen legibles, y este mecanismo de cifrado todavía no se ha implementado en MySQL. El valor HMAC es un resumen criptográfico con clave, no un dato cifrado: permite realizar comparaciones, pero no proporciona la misma confidencialidad que la columna cifrada.

### MySQL: configuración TLS

El laboratorio incluye un certificado de servidor autofirmado para MySQL. La conexión TLS se inspeccionó utilizando el cliente de MySQL con verificación del certificado y del nombre del servidor habilitada.

En la sesión de prueba observada se negoció **TLS 1.3**, con el conjunto de cifrado **`TLS\_AES\_128\_GCM\_SHA256`**.

El certificado está destinado al laboratorio local. Un certificado autofirmado no sustituye a un certificado emitido y gestionado por una autoridad de certificación de confianza para un entorno de producción.

### Auditoría y observabilidad

El registro de actividad permite inspeccionar qué recibe y ejecuta realmente cada motor de base de datos.

La configuración de PostgreSQL habilita el registro de conexiones, desconexiones y sentencias SQL. El laboratorio también consulta el registro general de consultas de MySQL.

Estos registros permiten relacionar las entradas de prueba con las sentencias SQL, los resultados de las transacciones, los errores, las confirmaciones (`COMMIT`) y las reversiones (`ROLLBACK`). Los registros constituyen una fuente de evidencias para el análisis, pero por sí solos no son un sistema de detección de intrusiones ni de generación de alertas.

> \[!NOTE]
> El registro detallado de consultas puede exponer valores introducidos y otra información sensible. Está habilitado para las pruebas controladas del laboratorio; antes de utilizar una configuración similar en producción, habría que revisar, restringir y proteger adecuadamente estos registros.

\---

## Arquitectura

Los dos entornos comparten el mismo objetivo de aprendizaje, pero utilizan proyectos Compose independientes.

```mermaid
flowchart TB
    subgraph BASELINE\["Entorno Baseline"]
        VAPP\["Aplicación Python<br/>vulnerable.py"]
        BPG\[("PostgreSQL 15<br/>autenticación permisiva")]
        BMY\[("MySQL 8<br/>acceso administrativo débil")]
        VAPP --> BPG
        VAPP --> BMY
    end

    subgraph SECURE\["Entorno Secure"]
        SAPP\["Aplicación Python<br/>seguro.py"]
        SPG\[("PostgreSQL 15")]
        SMY\[("MySQL 8")]
        SECRETS\["Secretos de Docker"]
        CRYPTO\["Funciones pgcrypto<br/>cifrado / descifrado / HMAC"]
        SAPP -->|"SQL parametrizado"| SPG
        SAPP -->|"SQL parametrizado"| SMY
        SECRETS -->|"Secreto criptográfico"| SPG
        SPG --- CRYPTO
    end
```

### Límites de seguridad

* Los entornos Baseline y Secure utilizan configuraciones Compose y volúmenes persistentes independientes.
* En el entorno Secure, los servicios de bases de datos están conectados a la red interna de la aplicación y sus puertos no se publican en el equipo anfitrión.
* Las credenciales de aplicación y el secreto criptográfico de PostgreSQL se entregan únicamente a los contenedores que los necesitan.
* La aplicación se conecta con sus propias cuentas de base de datos; las operaciones administrativas permanecen separadas.

\---

## Tecnologías utilizadas

|Componente|Tecnología|
|-|-|
|Aplicación|Python 3.11|
|Bases de datos relacionales|PostgreSQL 15, MySQL 8|
|Criptografía en PostgreSQL|`pgcrypto`|
|Controladores de base de datos|`psycopg2`, `PyMySQL`|
|Contenedores|Docker, Docker Compose v2|
|Entorno de trabajo|Windows PowerShell|
|Control de versiones|Git|

Python y los motores de bases de datos se ejecutan dentro de contenedores. Por tanto, no es necesario instalar Python localmente para ejecutar el laboratorio.

## Estructura del repositorio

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
├── secrets/                 # Archivos de secretos locales; excluidos de Git
├── .gitignore
└── README.md
```

La carpeta `secrets/` contiene credenciales locales y el secreto criptográfico de PostgreSQL. Debe permanecer excluida del control de versiones. Nunca se deben incluir en Git credenciales reales, claves privadas ni material privado de certificados.

\---

## Requisitos

* Docker Desktop con Docker Compose v2.
* Git.
* Windows PowerShell (los comandos documentados utilizan la sintaxis de PowerShell).

Las dependencias de la aplicación y de las bases de datos se instalan o proporcionan dentro de sus respectivos contenedores.

## Configuración

### Secretos locales

Antes de iniciar el entorno Secure, crea los archivos de secretos locales referenciados en `docker-compose.yml`.

La configuración actual utiliza:

|Archivo|Finalidad|
|-|-|
|`secrets/postgres_admin.secret`|Credencial administrativa de PostgreSQL|
|`secrets/postgres_app.secret`|Credencial de la aplicación para PostgreSQL|
|`secrets/postgres_crypto.secret`|Secreto utilizado por las funciones de cifrado y HMAC de PostgreSQL|
|`secrets/mysql_root.secret`|Credencial administrativa de MySQL|
|`secrets/mysql_app.secret`|Credencial de la aplicación para MySQL|

Para un **laboratorio nuevo**, ejecuta este bloque desde la raíz del repositorio. Genera 32 bytes aleatorios independientes para cada secreto y los guarda como 64 caracteres hexadecimales ASCII sin salto de línea. Este es el formato que exige el inicializador de MySQL. Si recuperas un laboratorio con datos existentes, utiliza sus secretos originales.

```powershell
New-Item -ItemType Directory -Force ./secrets | Out-Null
$rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
try {
    foreach ($name in 'postgres_admin', 'postgres_app', 'postgres_crypto', 'mysql_root', 'mysql_app') {
        $path = "./secrets/$name.secret"
        if (Test-Path -LiteralPath $path) { continue }
        $bytes = New-Object byte[] 32
        $rng.GetBytes($bytes)
        $hex = [BitConverter]::ToString($bytes).Replace('-', '')
        Set-Content -LiteralPath $path -Value $hex -Encoding ascii -NoNewline
    }
} finally {
    $rng.Dispose()
}
```

Conserva una copia de respaldo protegida del secreto criptográfico de PostgreSQL. Si se pierde, los correos cifrados pueden quedar irrecuperables. Sustituirlo sin un procedimiento planificado de migración de claves también impedirá descifrar los valores existentes y generar las mismas huellas HMAC.

Los secretos basados en archivos de Docker Compose son adecuados para este flujo de trabajo local. No deben confundirse con un sistema completo de gestión de claves y secretos para producción, como un gestor especializado o un KMS.

\---

## Puesta en marcha

Ejecuta los comandos desde la raíz del repositorio.

### 1\. Iniciar el entorno Baseline

Inicia los servicios de bases de datos vulnerables:

```powershell
docker compose -f compose.baseline.yml up -d postgres mysql
```

Comprueba el estado de los contenedores:

```powershell
docker compose -f compose.baseline.yml ps
```

Ejecuta la aplicación interactiva:

```powershell
docker compose -f compose.baseline.yml --profile interactive run --rm app
```

Utiliza este entorno únicamente para los ejercicios controlados descritos en este repositorio y en la memoria académica asociada.

Para detener el entorno Baseline:

```powershell
docker compose -f compose.baseline.yml down
```

### 2\. Iniciar el entorno Secure

Las figuras 21 y 34 documentan la conexión y la inspección del certificado. El siguiente procedimiento permite crear un certificado equivalente en otra instalación. La nueva huella y las fechas serán propias de esa instalación.

Si tu entorno ya tiene el certificado y la clave de la práctica, pasa directamente a la puesta en marcha. Para un clon limpio, crea primero el directorio de datos mediante el inicializador oficial de MySQL. Se usa un contenedor temporal sin acceso TCP para que el directorio esté inicializado antes de añadir la carpeta `tls`. El servicio definitivo utilizará ese mismo volumen.

En PowerShell, con Docker en marcha y los secretos ya creados:

```powershell
$volumes = docker volume ls --format '{{.Name}}'
if ($LASTEXITCODE -ne 0) { throw 'No se pudieron consultar los volúmenes.' }
if ($volumes -contains 'sql-lab-secure-mysql-data') {
    throw 'Ya existe el volumen MySQL del laboratorio. Conserva sus datos y revisa su configuración antes de continuar.'
}
docker compose run -d --no-deps --name sql-lab-tls-init mysql mysqld --skip-networking
if ($LASTEXITCODE -ne 0) { throw 'No se pudo crear el contenedor temporal.' }
```

Consulta el registro y espera el mensaje de que ha terminado la inicialización (`MySQL init process done. Ready for start up.`). Si aparece un error, revísalo antes de continuar.

```powershell
docker logs sql-lab-tls-init
```

Genera la clave y el certificado dentro del volumen con la cuenta de sistema `mysql`. El certificado incluye la IP utilizada por el cliente en las capturas. Ejecuta este bloque una sola vez en el contenedor temporal recién inicializado.

```powershell
docker exec --user mysql sql-lab-tls-init mkdir /var/lib/mysql/tls
if ($LASTEXITCODE -ne 0) { throw 'No se creó el directorio TLS.' }
docker exec --user mysql sql-lab-tls-init openssl req -x509 -newkey rsa:2048 -nodes -sha256 -days 365 -subj /CN=localhost -addext 'subjectAltName=DNS:localhost,IP:127.0.0.1' -keyout /var/lib/mysql/tls/server.key -out /var/lib/mysql/tls/server.crt
if ($LASTEXITCODE -ne 0) { throw 'Falló la generación del certificado.' }
docker exec --user mysql sql-lab-tls-init chmod 600 /var/lib/mysql/tls/server.key
if ($LASTEXITCODE -ne 0) { throw 'Revisa los permisos de la clave privada.' }
docker stop sql-lab-tls-init
if ($LASTEXITCODE -ne 0) { throw 'Revisa el estado del contenedor temporal.' }
docker rm sql-lab-tls-init
```

Después de crear los archivos de secretos locales, inicia los servicios de bases de datos del entorno seguro:

```powershell
docker compose up -d postgres mysql
```

Comprueba el estado de los servicios:

```powershell
docker compose ps
```

Cuando MySQL esté listo, reproduce la prueba TLS de la memoria. El comando abre una sesión TCP dentro del contenedor. Introduce la contraseña de la cuenta `app` correspondiente a `secrets/mysql_app.secret` cuando el cliente la solicite.

```powershell
docker compose exec mysql mysql --protocol=TCP -h 127.0.0.1 -u app -p --ssl-mode=VERIFY_IDENTITY --ssl-ca=/var/lib/mysql/tls/server.crt -D tienda -e "SHOW SESSION STATUS WHERE Variable_name IN ('Ssl_version','Ssl_cipher');"
```

La figura 34 muestra `TLSv1.3` y `TLS_AES_128_GCM_SHA256`. En una instalación nueva, recoge los dos valores que devuelva tu sesión. Para inspeccionar el certificado público:

```powershell
docker compose exec mysql openssl x509 -in /var/lib/mysql/tls/server.crt -noout -subject -issuer -dates -fingerprint -sha256 -ext subjectAltName
```

Ejecuta la aplicación interactiva segura:

```powershell
docker compose --profile interactive run --rm app
```

El menú de la aplicación permite realizar operaciones sobre PostgreSQL y MySQL mediante la implementación segura.

Para detener el entorno Secure:

```powershell
docker compose down
```

> \[!CAUTION]
> No añadas `-v` a ninguno de los comandos `docker compose down` salvo que quieras eliminar deliberadamente los volúmenes persistentes asociados. Al eliminarlos, también se destruyen los datos almacenados en las bases de datos.

\---

## Automatización y gestión con Makefile

El repositorio incluye un `Makefile` en su directorio raíz para centralizar la gestión de los entornos Baseline y Secure. Permite construir las imágenes de las aplicaciones, iniciar y detener los servicios, consultar su estado, comprobar la disponibilidad de las bases de datos y revisar sus registros.

Para utilizarlo se necesita **GNU Make**, además de Docker Desktop y Docker Compose v2. Ejecuta los comandos desde la raíz del repositorio.

### Ayuda y comprobaciones generales

Consulta los comandos disponibles:

```powershell
make help
```

|Comando|Función|
|-|-|
|`make check-tools`|Comprueba que Docker y Docker Compose están disponibles.|
|`make check-config`|Valida la configuración de los dos archivos Docker Compose.|
|`make check`|Agrupa las comprobaciones de herramientas y configuraciones.|
|`make status`|Muestra el estado de los servicios de ambos entornos.|

### Gestión del entorno Secure (F3)

|Comando|Función|
|-|-|
|`make secure-build`|Construye la imagen de la aplicación segura.|
|`make secure-up`|Inicia PostgreSQL y MySQL del entorno Secure.|
|`make secure-down`|Detiene los servicios del entorno Secure.|
|`make secure-status`|Muestra el estado de sus servicios.|
|`make secure-check`|Comprueba que PostgreSQL y MySQL responden.|
|`make secure-logs`|Muestra los últimos 100 registros de las bases de datos.|
|`make secure-logs-follow`|Sigue los registros en tiempo real.|
|`make secure-app`|Construye, si es necesario, y ejecuta la aplicación segura en modo interactivo.|

### Gestión del entorno Baseline (F0)

|Comando|Función|
|-|-|
|`make baseline-build`|Construye la imagen de la aplicación vulnerable.|
|`make baseline-up`|Inicia PostgreSQL y MySQL del entorno Baseline.|
|`make baseline-down`|Detiene los servicios del entorno Baseline.|
|`make baseline-status`|Muestra el estado de sus servicios.|
|`make baseline-check`|Comprueba que PostgreSQL y MySQL responden.|
|`make baseline-logs`|Muestra los últimos 100 registros de las bases de datos.|
|`make baseline-logs-follow`|Sigue los registros en tiempo real.|
|`make baseline-app`|Construye, si es necesario, y ejecuta la aplicación vulnerable en modo interactivo.|

### Secuencia básica de uso

Por ejemplo, para iniciar y utilizar el entorno Secure:

```powershell
make secure-up
make secure-check
make secure-app
```

Para detenerlo:

```powershell
make secure-down
```

En el entorno Baseline se utilizan los comandos equivalentes `baseline`:

```powershell
make baseline-up
make baseline-check
make baseline-app
make baseline-down
```

Los comandos `secure-down` y `baseline-down` detienen los contenedores y eliminan las redes asociadas, pero no borran los volúmenes persistentes ni los datos de las bases de datos. No añadas opciones para eliminar volúmenes salvo que quieras borrar esos datos deliberadamente.

**Alcance de las comprobaciones:** el Makefile automatiza tareas de gestión, validación de la configuración y comprobación de disponibilidad de los servicios. No realiza por sí mismo una auditoría integral de seguridad ni sustituye las pruebas técnicas documentadas en este README y en la memoria académica.

---

## Inicialización de las bases de datos

Los scripts de inicialización están diseñados para la primera configuración de las bases de datos.

* `init\_postgres\_secure.sql` crea las funciones criptográficas y la estructura segura de PostgreSQL, e inserta los registros iniciales utilizando las columnas de correo cifrado y HMAC.
* `init\_postgres\_secure.sh` crea o actualiza `appuser` y concede los permisos necesarios sobre la base de datos, la tabla, la secuencia y las funciones.
* Los archivos de inicialización correspondientes a MySQL configuran el entorno seguro de ese motor.

**Comportamiento de la inicialización de Docker:** las imágenes oficiales de bases de datos ejecutan los archivos montados en `/docker-entrypoint-initdb.d` cuando el directorio de datos se inicializa por primera vez y está vacío. Modificar un archivo de inicialización no hace que se vuelva a ejecutar automáticamente sobre un volumen existente. Las bases de datos ya creadas deben actualizarse o migrarse de forma deliberada; no elimines un volumen únicamente para forzar la ejecución de un script.

\---

## Validación y evidencias de las pruebas

El laboratorio se acompaña de una memoria académica que recoge los procedimientos, las capturas de terminal y la interpretación de los resultados.

Las principales áreas de validación son:

|Área|Qué se comprueba|
|-|-|
|Inyección SQL|Diferencias entre la concatenación de consultas en Baseline y las sentencias parametrizadas de la aplicación Secure.|
|Autenticación|Comportamiento de las cuentas deliberadamente débiles de Baseline frente a las cuentas específicas del entorno seguro.|
|Privilegios|Permisos efectivos asignados a la cuenta de aplicación.|
|Cifrado en PostgreSQL|Inspección directa de los valores `BYTEA` de `email\_enc` sin invocar la función de descifrado.|
|Búsqueda HMAC|Generación y comparación de huellas criptográficas de correo.|
|TLS en MySQL|Versión TLS negociada, conjunto de cifrado y verificación de la identidad del certificado desde el cliente de prueba.|
|Registros de auditoría|Sentencias SQL, conexiones, resultados de transacciones y errores registrados por los motores de bases de datos.|

La memoria académica debe considerarse el registro detallado de los experimentos. Este README describe la organización del repositorio y cómo ejecutar el laboratorio; no sustituye las evidencias de las pruebas ni afirma que se hayan cubierto todos los ataques o riesgos posibles.

\---

## Alcance actual y limitaciones

Este proyecto es un laboratorio educativo de bastionado, no una plataforma de bases de datos preparada para producción.

La implementación actual tiene los siguientes límites:

* El cifrado a nivel de columna de PostgreSQL protege la dirección de correo electrónico, no todos los datos personales ni los metadatos.
* El flujo equivalente de cifrado de correo a nivel de columna todavía no está implementado en MySQL.
* El valor HMAC de PostgreSQL permite búsquedas por coincidencia exacta y controles de unicidad, pero revela si dos registros contienen el mismo correo.
* La demostración TLS de MySQL utiliza un certificado autofirmado destinado a pruebas locales.
* El registro detallado de consultas es útil como evidencia, pero puede exponer valores sensibles.
* Los secretos de Docker Compose basados en archivos no proporcionan el ciclo de vida, la rotación, la auditoría y la gobernanza de accesos de una plataforma especializada de gestión de secretos.
* El cifrado a nivel de columna no cifra automáticamente el volumen de la base de datos, el sistema de archivos del equipo anfitrión, las copias de seguridad ni otros archivos.

### Posibles mejoras futuras

Entre las posibles ampliaciones del laboratorio se encuentran:

* Extender el modelo de protección a otros campos personales y evaluar una solución equivalente para MySQL.
* Incorporar almacenamiento gestionado de claves, rotación y un procedimiento documentado de recuperación.
* Sustituir el certificado del laboratorio por certificados emitidos por una autoridad de confianza y exigir la verificación TLS en todas las conexiones de la aplicación.
* Añadir alertas y correlación de eventos para detectar actividad sospechosa en las bases de datos.
* Crear pruebas automatizadas de regresión para la resistencia frente a inyecciones SQL, los permisos, el cifrado y la inicialización.
* Probar los procedimientos de copia de seguridad y restauración, incluida la recuperación del secreto criptográfico.

Estas propuestas corresponden a trabajo futuro y no se presentan como funcionalidades ya implementadas.

\---

## Uso responsable

SQL Security Lab está destinado a la formación, la investigación y las pruebas de seguridad autorizadas en un entorno local controlado.

El entorno Baseline debilita deliberadamente la autenticación y la construcción de consultas SQL. No lo expongas a redes públicas, no utilices datos personales reales ni pruebes sistemas sin autorización expresa. Mantén el entorno vulnerable aislado de redes y cuentas de producción.

El entorno Secure demuestra determinados controles defensivos, pero no ha sido sometido a una evaluación integral de seguridad para producción. Cualquier despliegue real requeriría un modelo de amenazas específico, una revisión de seguridad, supervisión operativa, planificación de copias de seguridad y recuperación, procedimientos de gestión de claves y bastionado adaptado al entorno.

