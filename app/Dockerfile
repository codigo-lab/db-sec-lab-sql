# Python 3.11 sobre Debian Bookworm
FROM python:3.11-slim-bookworm

# Configuración del entorno
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1

WORKDIR /app

# Instalar dependencias fijadas
COPY requirements.txt /tmp/requirements.txt

RUN python -m pip install --no-cache-dir \
    --requirement /tmp/requirements.txt \
    && groupadd --system --gid 10001 app \
    && useradd --system --uid 10001 --gid app \
       --no-create-home --home-dir /nonexistent \
       --shell /usr/sbin/nologin app \
    && rm /tmp/requirements.txt

# Copiar aplicación
COPY --chown=10001:10001 . /app

# Ejecutar sin privilegios de administrador
USER 10001:10001

CMD ["python", "vulnerable.py"]