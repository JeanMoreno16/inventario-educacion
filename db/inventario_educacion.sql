/* =====================================================================
   BASE DE DATOS: inventario_educacion
   Motor: SQL Server (ejecutar en SSMS)
   Este script se puede ejecutar completo varias veces: si la base ya
   existe, la elimina y la crea de nuevo desde cero.
   ===================================================================== */

USE master;
GO

IF DB_ID('inventario_educacion') IS NOT NULL
BEGIN
    ALTER DATABASE inventario_educacion SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE inventario_educacion;
END
GO

CREATE DATABASE inventario_educacion;
GO

USE inventario_educacion;
GO

/* =====================================================================
   1. FUNCIÓN: validar cédula ecuatoriana (algoritmo módulo 10)
   ===================================================================== */
CREATE FUNCTION dbo.fn_validar_cedula (@ced VARCHAR(10))
RETURNS BIT
AS
BEGIN
    -- 10 dígitos numéricos
    IF @ced IS NULL OR LEN(@ced) <> 10 OR @ced LIKE '%[^0-9]%'
        RETURN 0;

    -- Provincia válida (01-24) o 30 (ecuatorianos en el exterior)
    DECLARE @prov INT = CAST(LEFT(@ced, 2) AS INT);
    IF @prov NOT BETWEEN 1 AND 24 AND @prov <> 30
        RETURN 0;

    -- Tercer dígito menor a 6 (persona natural)
    IF CAST(SUBSTRING(@ced, 3, 1) AS INT) >= 6
        RETURN 0;

    -- Dígito verificador
    DECLARE @i INT = 1, @suma INT = 0, @d INT;
    WHILE @i <= 9
    BEGIN
        SET @d = CAST(SUBSTRING(@ced, @i, 1) AS INT)
                 * CASE WHEN @i % 2 = 1 THEN 2 ELSE 1 END;
        IF @d > 9 SET @d = @d - 9;
        SET @suma += @d;
        SET @i += 1;
    END

    IF (10 - (@suma % 10)) % 10 = CAST(RIGHT(@ced, 1) AS INT)
        RETURN 1;

    RETURN 0;
END;
GO

/* =====================================================================
   2. TABLA: tbl_propietario_educacion
   ===================================================================== */
CREATE TABLE tbl_propietario_educacion (
    id_propietario   INT IDENTITY(1,1) NOT NULL,       -- Autoincremental PK
    ced_propietario  VARCHAR(10)  NOT NULL,            -- Validada
    ape_propietario  VARCHAR(100) NOT NULL,
    nom_propietario  VARCHAR(100) NOT NULL,
    cor_propietario  VARCHAR(100) NULL,
    tel_propietario  VARCHAR(15)  NULL,
    CONSTRAINT PK_propietario PRIMARY KEY (id_propietario),
    CONSTRAINT UQ_propietario_ced UNIQUE (ced_propietario),
    CONSTRAINT CK_propietario_ced
        CHECK (dbo.fn_validar_cedula(ced_propietario) = 1),
    CONSTRAINT CK_propietario_correo
        CHECK (cor_propietario IS NULL OR cor_propietario LIKE '%_@_%._%'),
    CONSTRAINT CK_propietario_tel
        CHECK (tel_propietario IS NULL OR tel_propietario NOT LIKE '%[^0-9+]%')
);
GO

/* =====================================================================
   3. TABLA: tbl_bienes
   ===================================================================== */
CREATE TABLE tbl_bienes (
    id_bien   INT IDENTITY(1,1) NOT NULL,              -- Autoincremental PK
    -- Código generado automáticamente: BIE-000001, BIE-000002, ...
    cod_bien  AS ('BIE-' + RIGHT('000000' + CAST(id_bien AS VARCHAR(10)), 6)) PERSISTED,
    nom_bien  VARCHAR(240) NOT NULL,                   -- Solo mayúsculas
    ubi_bien  VARCHAR(100) NOT NULL,
    est_bien  VARCHAR(50)  NOT NULL,                   -- BUENO, MALO, REGULAR, EXCELENTE
    usu_bien  VARCHAR(15)  NOT NULL,                   -- Quién registra
    pro_bien  VARCHAR(10)  NULL,                       -- A quién se asigna (cédula)
    CONSTRAINT PK_bienes PRIMARY KEY (id_bien),
    CONSTRAINT CK_bienes_nom_mayus
        CHECK (nom_bien = UPPER(nom_bien) COLLATE Latin1_General_BIN),
    CONSTRAINT CK_bienes_estado
        CHECK (est_bien IN ('BUENO', 'MALO', 'REGULAR', 'EXCELENTE')),
    CONSTRAINT FK_bienes_propietario
        FOREIGN KEY (pro_bien)
        REFERENCES tbl_propietario_educacion (ced_propietario)
);
GO

CREATE INDEX IX_bienes_pro_bien ON tbl_bienes (pro_bien);
GO

/* =====================================================================
   4. PROCEDIMIENTOS ALMACENADOS
   ===================================================================== */

-- Registrar propietario (convierte textos a mayúsculas)
CREATE PROCEDURE dbo.sp_registrar_propietario
    @ced VARCHAR(10),
    @ape VARCHAR(100),
    @nom VARCHAR(100),
    @cor VARCHAR(100) = NULL,
    @tel VARCHAR(15)  = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF dbo.fn_validar_cedula(@ced) = 0
    BEGIN
        RAISERROR('La cédula ingresada no es válida.', 16, 1);
        RETURN;
    END

    INSERT INTO tbl_propietario_educacion
        (ced_propietario, ape_propietario, nom_propietario, cor_propietario, tel_propietario)
    VALUES
        (@ced, UPPER(@ape), UPPER(@nom), LOWER(@cor), @tel);

    SELECT SCOPE_IDENTITY() AS id_propietario;
END;
GO

-- Registrar bien (convierte nombre y estado a mayúsculas)
CREATE PROCEDURE dbo.sp_registrar_bien
    @nom VARCHAR(240),
    @ubi VARCHAR(100),
    @est VARCHAR(50),
    @usu VARCHAR(15),
    @pro VARCHAR(10) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO tbl_bienes (nom_bien, ubi_bien, est_bien, usu_bien, pro_bien)
    VALUES (UPPER(@nom), @ubi, UPPER(@est), @usu, @pro);

    SELECT id_bien, cod_bien
    FROM tbl_bienes
    WHERE id_bien = SCOPE_IDENTITY();
END;
GO

-- Asignar (o reasignar) un bien a un propietario
CREATE PROCEDURE dbo.sp_asignar_bien
    @id_bien INT,
    @ced     VARCHAR(10)
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE tbl_bienes
    SET pro_bien = @ced
    WHERE id_bien = @id_bien;

    IF @@ROWCOUNT = 0
        RAISERROR('El bien indicado no existe.', 16, 1);
END;
GO

/* =====================================================================
   5. VISTA: inventario con datos del propietario
   ===================================================================== */
CREATE VIEW dbo.vw_inventario AS
SELECT
    b.id_bien,
    b.cod_bien,
    b.nom_bien,
    b.ubi_bien,
    b.est_bien,
    b.usu_bien AS registrado_por,
    p.ced_propietario,
    p.ape_propietario + ' ' + p.nom_propietario AS propietario
FROM tbl_bienes b
LEFT JOIN tbl_propietario_educacion p
       ON p.ced_propietario = b.pro_bien;
GO

/* =====================================================================
   6. DATOS DE PRUEBA
   ===================================================================== */
EXEC dbo.sp_registrar_propietario
     @ced = '1710034065', @ape = 'Perez Gomez', @nom = 'Juan Carlos',
     @cor = 'juan.perez@educacion.gob.ec', @tel = '0991234567';

EXEC dbo.sp_registrar_propietario
     @ced = '1713175071', @ape = 'Lopez Mora', @nom = 'Maria Elena',
     @cor = 'maria.lopez@educacion.gob.ec', @tel = '0987654321';

EXEC dbo.sp_registrar_bien
     @nom = 'Laptop HP ProBook', @ubi = 'Aula 3', @est = 'Bueno',
     @usu = 'ADMIN', @pro = '1710034065';

EXEC dbo.sp_registrar_bien
     @nom = 'Proyector Epson', @ubi = 'Sala de profesores', @est = 'Regular',
     @usu = 'ADMIN', @pro = '1713175071';

EXEC dbo.sp_registrar_bien
     @nom = 'Pizarra acrilica', @ubi = 'Aula 1', @est = 'Excelente',
     @usu = 'ADMIN';   -- sin asignar
GO

/* =====================================================================
   7. CONSULTAS DE VERIFICACIÓN
   ===================================================================== */
SELECT * FROM tbl_propietario_educacion;
SELECT * FROM tbl_bienes;
SELECT * FROM dbo.vw_inventario;
GO

/* =====================================================================
   8. PRUEBAS DE VALIDACIÓN (descomenta una por una; deben dar error)
   ===================================================================== */
-- Cédula inválida:
-- EXEC dbo.sp_registrar_propietario @ced='1234567890', @ape='X', @nom='Y';

-- Nombre con minúsculas (INSERT directo, sin procedimiento):
-- INSERT INTO tbl_bienes (nom_bien, ubi_bien, est_bien, usu_bien)
-- VALUES ('laptop', 'Aula 1', 'BUENO', 'ADMIN');

-- Estado no permitido:
-- INSERT INTO tbl_bienes (nom_bien, ubi_bien, est_bien, usu_bien)
-- VALUES ('MESA', 'Aula 1', 'DAÑADO', 'ADMIN');

-- Propietario que no existe:
-- INSERT INTO tbl_bienes (nom_bien, ubi_bien, est_bien, usu_bien, pro_bien)
-- VALUES ('SILLA', 'Aula 1', 'BUENO', 'ADMIN', '0102030405');
