/* =====================================================================
   BASE DE DATOS: inventario_educacion
   Motor: MySQL 8 / MariaDB 10.5+ (WAMP + phpMyAdmin)
   Cómo usarlo: phpMyAdmin -> pestaña "Importar" -> elegir este archivo
   -> "Continuar".
   Este script se puede ejecutar completo varias veces: si la base ya
   existe, la elimina y la crea de nuevo desde cero.
   (Versión original para SQL Server: inventario_educacion_sqlserver.sql)
   ===================================================================== */

SET NAMES utf8mb4;

DROP DATABASE IF EXISTS inventario_educacion;

CREATE DATABASE inventario_educacion
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE inventario_educacion;

/* =====================================================================
   1. FUNCIÓN: validar cédula ecuatoriana (algoritmo módulo 10)
   ===================================================================== */
DELIMITER $$

CREATE FUNCTION fn_validar_cedula (p_ced VARCHAR(10))
RETURNS TINYINT
DETERMINISTIC
NO SQL
BEGIN
    DECLARE v_prov INT;
    DECLARE v_i    INT DEFAULT 1;
    DECLARE v_suma INT DEFAULT 0;
    DECLARE v_d    INT;

    -- 10 dígitos numéricos
    IF p_ced IS NULL OR p_ced NOT REGEXP '^[0-9]{10}$' THEN
        RETURN 0;
    END IF;

    -- Provincia válida (01-24) o 30 (ecuatorianos en el exterior)
    SET v_prov = CAST(LEFT(p_ced, 2) AS UNSIGNED);
    IF v_prov NOT BETWEEN 1 AND 24 AND v_prov <> 30 THEN
        RETURN 0;
    END IF;

    -- Tercer dígito menor a 6 (persona natural)
    IF CAST(SUBSTRING(p_ced, 3, 1) AS UNSIGNED) >= 6 THEN
        RETURN 0;
    END IF;

    -- Dígito verificador
    WHILE v_i <= 9 DO
        SET v_d = CAST(SUBSTRING(p_ced, v_i, 1) AS UNSIGNED)
                  * IF(v_i % 2 = 1, 2, 1);
        IF v_d > 9 THEN
            SET v_d = v_d - 9;
        END IF;
        SET v_suma = v_suma + v_d;
        SET v_i = v_i + 1;
    END WHILE;

    IF (10 - (v_suma % 10)) % 10 = CAST(RIGHT(p_ced, 1) AS UNSIGNED) THEN
        RETURN 1;
    END IF;

    RETURN 0;
END$$

DELIMITER ;

/* =====================================================================
   2. TABLA: tbl_propietario_educacion
   ===================================================================== */
CREATE TABLE tbl_propietario_educacion (
    id_propietario   INT          NOT NULL AUTO_INCREMENT,   -- Autoincremental PK
    ced_propietario  VARCHAR(10)  NOT NULL,                  -- Validada (trigger)
    ape_propietario  VARCHAR(100) NOT NULL,
    nom_propietario  VARCHAR(100) NOT NULL,
    car_propietario  VARCHAR(100) NULL,                      -- Cargo
    tel_propietario  VARCHAR(15)  NULL,
    CONSTRAINT PK_propietario PRIMARY KEY (id_propietario),
    CONSTRAINT UQ_propietario_ced UNIQUE (ced_propietario),
    CONSTRAINT CK_propietario_tel
        CHECK (tel_propietario IS NULL OR tel_propietario REGEXP '^[0-9+]*$')
) ENGINE = InnoDB;

/* MySQL no permite usar funciones propias dentro de un CHECK,
   por eso la cédula se valida con triggers (al insertar y al modificar). */
DELIMITER $$

CREATE TRIGGER trg_propietario_ced_ins
BEFORE INSERT ON tbl_propietario_educacion
FOR EACH ROW
BEGIN
    IF fn_validar_cedula(NEW.ced_propietario) = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'CK_propietario_ced: la cédula no es válida.';
    END IF;
END$$

CREATE TRIGGER trg_propietario_ced_upd
BEFORE UPDATE ON tbl_propietario_educacion
FOR EACH ROW
BEGIN
    IF fn_validar_cedula(NEW.ced_propietario) = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'CK_propietario_ced: la cédula no es válida.';
    END IF;
END$$

DELIMITER ;

/* =====================================================================
   3. TABLA: tbl_bienes
   ===================================================================== */
CREATE TABLE tbl_bienes (
    id_bien   INT          NOT NULL AUTO_INCREMENT,          -- Autoincremental PK
    -- Código automático: BIE-000001, BIE-000002, ...
    -- MySQL no permite columnas calculadas a partir de un AUTO_INCREMENT,
    -- por eso lo llena el procedimiento sp_registrar_bien.
    cod_bien  VARCHAR(10)  NULL,
    nom_bien  VARCHAR(240) NOT NULL,                         -- Solo mayúsculas
    ubi_bien  VARCHAR(100) NOT NULL,
    est_bien  VARCHAR(50)  NOT NULL,                         -- BUENO, MALO, REGULAR, EXCELENTE
    usu_bien  VARCHAR(15)  NOT NULL,                         -- Quién registra
    pro_bien  VARCHAR(10)  NULL,                             -- A quién se asigna (cédula)
    CONSTRAINT PK_bienes PRIMARY KEY (id_bien),
    CONSTRAINT UQ_bienes_cod UNIQUE (cod_bien),
    CONSTRAINT CK_bienes_nom_mayus
        CHECK (nom_bien = UPPER(nom_bien) COLLATE utf8mb4_bin),
    CONSTRAINT CK_bienes_estado
        CHECK (est_bien IN ('BUENO', 'MALO', 'REGULAR', 'EXCELENTE')),
    CONSTRAINT FK_bienes_propietario
        FOREIGN KEY (pro_bien)
        REFERENCES tbl_propietario_educacion (ced_propietario)
) ENGINE = InnoDB;

CREATE INDEX IX_bienes_pro_bien ON tbl_bienes (pro_bien);

/* =====================================================================
   3.1 TABLA: tbl_usuario (usuarios que pueden entrar al sistema)
   La contraseña NO se guarda en texto plano: se guarda cifrada (hash)
   con werkzeug.security desde Python.
   ===================================================================== */
CREATE TABLE tbl_usuario (
    id_usuario  INT          NOT NULL AUTO_INCREMENT,
    usu_usuario VARCHAR(15)  NOT NULL,                       -- Nombre de usuario
    cla_usuario VARCHAR(255) NOT NULL,                       -- Contraseña cifrada
    nom_usuario VARCHAR(100) NOT NULL,                       -- Nombre para mostrar
    CONSTRAINT PK_usuario PRIMARY KEY (id_usuario),
    CONSTRAINT UQ_usuario_usu UNIQUE (usu_usuario)
) ENGINE = InnoDB;

/* =====================================================================
   4. PROCEDIMIENTOS ALMACENADOS
   ===================================================================== */
DELIMITER $$

-- Registrar propietario (convierte textos a mayúsculas)
CREATE PROCEDURE sp_registrar_propietario (
    IN p_ced VARCHAR(10),
    IN p_ape VARCHAR(100),
    IN p_nom VARCHAR(100),
    IN p_car VARCHAR(100),
    IN p_tel VARCHAR(15)
)
BEGIN
    IF fn_validar_cedula(p_ced) = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'CK_propietario_ced: la cédula no es válida.';
    END IF;

    INSERT INTO tbl_propietario_educacion
        (ced_propietario, ape_propietario, nom_propietario, car_propietario, tel_propietario)
    VALUES
        (p_ced, UPPER(p_ape), UPPER(p_nom), UPPER(p_car), p_tel);

    SELECT LAST_INSERT_ID() AS id_propietario;
END$$

-- Registrar bien (convierte nombre y estado a mayúsculas y genera el código)
CREATE PROCEDURE sp_registrar_bien (
    IN p_nom VARCHAR(240),
    IN p_ubi VARCHAR(100),
    IN p_est VARCHAR(50),
    IN p_usu VARCHAR(15),
    IN p_pro VARCHAR(10)
)
BEGIN
    DECLARE v_id INT;

    INSERT INTO tbl_bienes (nom_bien, ubi_bien, est_bien, usu_bien, pro_bien)
    VALUES (UPPER(p_nom), p_ubi, UPPER(p_est), p_usu, p_pro);

    SET v_id = LAST_INSERT_ID();

    UPDATE tbl_bienes
    SET cod_bien = CONCAT('BIE-', LPAD(v_id, 6, '0'))
    WHERE id_bien = v_id;

    SELECT id_bien, cod_bien
    FROM tbl_bienes
    WHERE id_bien = v_id;
END$$

-- Asignar (o reasignar) un bien a un propietario
CREATE PROCEDURE sp_asignar_bien (
    IN p_id_bien INT,
    IN p_ced     VARCHAR(10)
)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM tbl_bienes WHERE id_bien = p_id_bien) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El bien indicado no existe.';
    END IF;

    UPDATE tbl_bienes
    SET pro_bien = p_ced
    WHERE id_bien = p_id_bien;
END$$

DELIMITER ;

/* =====================================================================
   5. VISTA: inventario con datos del propietario
   ===================================================================== */
CREATE VIEW vw_inventario AS
SELECT
    b.id_bien,
    b.cod_bien,
    b.nom_bien,
    b.ubi_bien,
    b.est_bien,
    b.usu_bien AS registrado_por,
    p.ced_propietario,
    CONCAT(p.ape_propietario, ' ', p.nom_propietario) AS propietario
FROM tbl_bienes b
LEFT JOIN tbl_propietario_educacion p
       ON p.ced_propietario = b.pro_bien;

/* =====================================================================
   6. DATOS DE PRUEBA
   ===================================================================== */
-- Usuario de prueba para el login:  usuario: admin   contraseña: admin123
INSERT INTO tbl_usuario (usu_usuario, cla_usuario, nom_usuario) VALUES
('admin', 'scrypt:32768:8:1$os26Xv82ZJDWOxDf$437226dcc2597ce2d4017e7fe9d1a75ad37a90c80cd9625fdca1d843055e988829877579eef3518a284b1b8c33dd9a55a4edd0d15c5468d24996bd9ee93678c2', 'Administrador');

CALL sp_registrar_propietario('1710034065', 'Perez Gomez', 'Juan Carlos', 'Docente', '0991234567');
CALL sp_registrar_propietario('1713175071', 'Lopez Mora',  'Maria Elena', 'Rectora', '0987654321');

CALL sp_registrar_bien('Laptop HP ProBook', 'Aula 3',             'Bueno',     'ADMIN', '1710034065');
CALL sp_registrar_bien('Proyector Epson',   'Sala de profesores', 'Regular',   'ADMIN', '1713175071');
CALL sp_registrar_bien('Pizarra acrilica',  'Aula 1',             'Excelente', 'ADMIN', NULL);  -- sin asignar

/* =====================================================================
   7. CONSULTAS DE VERIFICACIÓN
   ===================================================================== */
SELECT id_usuario, usu_usuario, nom_usuario FROM tbl_usuario;
SELECT * FROM tbl_propietario_educacion;
SELECT * FROM tbl_bienes;
SELECT * FROM vw_inventario;

/* =====================================================================
   8. PRUEBAS DE VALIDACIÓN (ejecútalas una por una en la pestaña SQL;
      todas deben dar error)
   ===================================================================== */
-- Cédula inválida:
-- CALL sp_registrar_propietario('1234567890', 'X', 'Y', NULL, NULL);

-- Nombre con minúsculas (INSERT directo, sin procedimiento):
-- INSERT INTO tbl_bienes (nom_bien, ubi_bien, est_bien, usu_bien)
-- VALUES ('laptop', 'Aula 1', 'BUENO', 'ADMIN');

-- Estado no permitido:
-- INSERT INTO tbl_bienes (nom_bien, ubi_bien, est_bien, usu_bien)
-- VALUES ('MESA', 'Aula 1', 'DAÑADO', 'ADMIN');

-- Propietario que no existe:
-- INSERT INTO tbl_bienes (nom_bien, ubi_bien, est_bien, usu_bien, pro_bien)
-- VALUES ('SILLA', 'Aula 1', 'BUENO', 'ADMIN', '0102030405');
