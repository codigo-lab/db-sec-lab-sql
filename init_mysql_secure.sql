
-- ============================================================
-- SQL SECURITY LAB
-- F3 - INICIALIZACION SEGURA DE MYSQL
--
-- Configuración segura de la base de datos MySQL
-- Creacion de la estructura de datos y carga inicial.
-- La gestion de usuarios y privilegios se realiza
-- mediante un script independiente.
-- ============================================================

-- ------------------------------------------------------------
-- 1. SELECCION DE LA BASE DE DATOS
-- ------------------------------------------------------------

USE tienda;

-- ------------------------------------------------------------
-- 2. CREACION DE LA TABLA PRINCIPAL
-- ------------------------------------------------------------

CREATE TABLE IF NOT EXISTS usuarios (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    email VARCHAR(254) NOT NULL UNIQUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    INDEX idx_usuarios_nombre (nombre)

) ENGINE=InnoDB
  DEFAULT CHARACTER SET=utf8mb4
  COLLATE=utf8mb4_0900_ai_ci;

-- ------------------------------------------------------------
-- 3. CARGA DE DATOS INICIALES
--
-- Se utilizan los mismos datos ficticios que en PostgreSQL
-- y en el entorno baseline para permitir comparaciones.
-- ------------------------------------------------------------

INSERT INTO usuarios (nombre, email)
VALUES
    ('Ana Garcia', 'ana@example.test'),
    ('Carlos Martin', 'carlos@example.test'),
    ('Laura Sanchez', 'laura@example.test'),
    ('David Lopez', 'david@example.test'),
    ('Marta Ruiz', 'marta@example.test');

-- ============================================================
-- FIN DE LA INICIALIZACION DE MYSQL
-- ============================================================
