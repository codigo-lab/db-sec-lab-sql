-- =====================================================
-- SQL SECURITY LAB
-- F0 - BASELINE MYSQL
-- Datos ficticios para pruebas controladas
-- Inicialización de la base de datos MySQL del entorno vulnerable
-- =====================================================

USE tienda;

-- Tabla principal de usuarios
CREATE TABLE IF NOT EXISTS usuarios (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    email VARCHAR(254) NOT NULL UNIQUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_usuarios_nombre (nombre)
);

-- Datos de prueba
INSERT INTO usuarios (nombre, email)
VALUES
    ('Ana Garcia', 'ana@example.test'),
    ('Carlos Martin', 'carlos@example.test'),
    ('Laura Sanchez', 'laura@example.test'),
    ('David Lopez', 'david@example.test'),
    ('Marta Ruiz', 'marta@example.test');