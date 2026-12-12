Integrantes: Jean Moreno, Erick Guillen

# Inventario Educación

Sistema web para registrar y consultar los **bienes** de una institución educativa y los **propietarios** a quienes se asignan. Está hecho con **Python (Flask)** y una base de datos **MySQL / MariaDB** administrada con **phpMyAdmin** (WAMP).

> El proyecto se hizo primero en SQL Server y luego se migró a MySQL. Los dos scripts están en la carpeta `db/`.

## Datos del proyecto


| **Repositorio** | https://github.com/JeanMoreno16/inventario-educacion |

---

## Contenido

1. [Qué hace el sistema](#1-qué-hace-el-sistema)
2. [Tecnologías usadas](#2-tecnologías-usadas)
3. [Estructura del proyecto](#3-estructura-del-proyecto)
4. [Modelo de la base de datos](#4-modelo-de-la-base-de-datos)
5. [Requisitos previos](#5-requisitos-previos)
6. [Instalación paso a paso](#6-instalación-paso-a-paso)
7. [Cómo usar el formulario](#7-cómo-usar-el-formulario)
8. [Pruebas sugeridas](#8-pruebas-sugeridas)
9. [Solución de problemas](#9-solución-de-problemas)
10. [Capturas de pantalla](#10-capturas-de-pantalla)
11. [Migración de SQL Server a MySQL](#11-migración-de-sql-server-a-mysql)

---

## 1. Qué hace el sistema

- Registra **propietarios** (cédula, apellidos, nombres, cargo y teléfono).
- Registra **bienes** (nombre, ubicación, estado, quién lo registra y a quién se asigna).
- Genera automáticamente el **código del bien** con el formato `BIE-000001`.
- Muestra una tabla con el **inventario completo** y el propietario de cada bien.
- Valida los datos tanto en el formulario como en la base de datos:
  - La **cédula ecuatoriana** debe ser real (provincia, tercer dígito y dígito verificador).
  - No se pueden repetir cédulas.
  - El **nombre del bien** se guarda siempre en **MAYÚSCULAS**.
  - El **estado** solo puede ser `BUENO`, `REGULAR`, `MALO` o `EXCELENTE`.
  - Un bien solo se puede asignar a un propietario que exista.

## 2. Tecnologías usadas

| Tecnología | Para qué se usa |
|---|---|
| **MySQL / MariaDB** (WAMP) | Base de datos donde se guardan los datos |
| **phpMyAdmin** | Administrar la base de datos desde el navegador |
| **Python 3.10+** | Lenguaje del programa |
| **Flask** | Convierte el programa en una página web |
| **PyMySQL** | Conexión entre Python y MySQL |
| **python-dotenv** | Lee la configuración privada del archivo `.env` |
| **HTML y CSS** | Pantalla del formulario |
| **Git y GitHub** | Control de versiones y trabajo en equipo |

## 3. Estructura del proyecto

```
inventario-educacion/
├── app.py                          # Programa principal (rutas y conexión a la base)
├── templates/
│   └── index.html                  # Pantalla: formularios y tabla
├── db/
│   ├── inventario_educacion_mysql.sql      # Script para MySQL/MariaDB (phpMyAdmin)
│   └── inventario_educacion_sqlserver.sql  # Script original para SQL Server
├── docs/
│   └── capturas/                   # Capturas de pantalla para este README
├── requirements.txt                # Librerías de Python necesarias
├── .env.example                    # Plantilla de configuración
├── .gitignore                      # Archivos que Git no sube (.env, venv, etc.)
└── README.md                       # Este archivo
```

> El archivo `.env` (con los datos reales de conexión) **no se sube a GitHub**: cada persona crea el suyo a partir de `.env.example`.

## 4. Modelo de la base de datos

**Base de datos:** `inventario_educacion`

### Tabla `tbl_propietario_educacion`

| Columna | Tipo | Descripción |
|---|---|---|
| `id_propietario` | INT, autoincremental, PK | Identificador |
| `ced_propietario` | VARCHAR(10), único | Cédula validada |
| `ape_propietario` | VARCHAR(100) | Apellidos |
| `nom_propietario` | VARCHAR(100) | Nombres |
| `car_propietario` | VARCHAR(100), opcional | Cargo |
| `tel_propietario` | VARCHAR(15), opcional | Teléfono |

### Tabla `tbl_bienes`

| Columna | Tipo | Descripción |
|---|---|---|
| `id_bien` | INT, autoincremental, PK | Identificador |
| `cod_bien` | VARCHAR(10), único | Código automático: `BIE-000001` (lo genera `sp_registrar_bien`) |
| `nom_bien` | VARCHAR(240) | Nombre del bien, solo mayúsculas |
| `ubi_bien` | VARCHAR(100) | Ubicación |
| `est_bien` | VARCHAR(50) | `BUENO`, `REGULAR`, `MALO` o `EXCELENTE` |
| `usu_bien` | VARCHAR(15) | Quién registra el bien |
| `pro_bien` | VARCHAR(10), opcional, FK | Cédula del propietario al que se asigna |

**Relación:** `tbl_bienes.pro_bien` → `tbl_propietario_educacion.ced_propietario`

### Otros objetos de la base

| Objeto | Función |
|---|---|
| `fn_validar_cedula` | Función que valida la cédula ecuatoriana (módulo 10) |
| `trg_propietario_ced_ins` / `trg_propietario_ced_upd` | Triggers que rechazan cédulas inválidas al insertar o modificar |
| `sp_registrar_propietario` | Procedimiento que registra un propietario |
| `sp_registrar_bien` | Procedimiento que registra un bien |
| `sp_asignar_bien` | Procedimiento que asigna o reasigna un bien |
| `vw_inventario` | Vista que une bienes con sus propietarios |

## 5. Requisitos previos

Antes de instalar, comprueba que tienes:

- [ ] **Windows 10 u 11**
- [ ] **WAMP Server** (incluye Apache, MySQL, MariaDB y phpMyAdmin). El ícono de WAMP debe estar en **verde**
- [ ] **Python 3.10 o superior** (en la instalación, marcar *"Add python.exe to PATH"*)
- [ ] **Git**
- [ ] **VS Code** con la extensión *Python* (recomendado)

Para comprobar Python y Git, abre una terminal y ejecuta:

```
python --version
git --version
```

## 6. Instalación paso a paso

### Paso 1. Clonar el repositorio

```
git clone https://github.com/JeanMoreno16/inventario-educacion.git
cd inventario-educacion
```

También puedes hacerlo desde VS Code: `Ctrl + Shift + P` → **Git: Clone** → pegar la URL.

### Paso 2. Crear la base de datos

1. Inicia **WAMP** y espera a que el ícono se ponga en **verde**.
2. Abre en el navegador **http://localhost** (página de inicio de WAMP). En la sección *Tools* (Herramientas) haz clic en **phpMyAdmin**. En esa misma página aparecen los puertos: **anota el puerto** del motor que vas a usar (normalmente `3306` es MySQL y `3307` es MariaDB).
   > La dirección de phpMyAdmin cambia según la versión de WAMP (por ejemplo `http://localhost/phpmyadmin5.2.3`), por eso es mejor entrar desde la página de inicio.
3. Inicia sesión con el usuario `root` y la contraseña vacía. En *Elección del servidor* elige **MySQL** o **MariaDB**: el mismo motor cuyo puerto anotaste.
4. Entra a la pestaña **Importar**, pulsa **Seleccionar archivo**, elige `db/inventario_educacion_mysql.sql` y pulsa **Continuar** (o **Importar**).
5. A la izquierda aparecerá la base `inventario_educacion` con sus tablas, la vista y, en **Rutinas**, la función y los procedimientos.

> ⚠️ **Advertencia:** el script **elimina y vuelve a crear** la base `inventario_educacion` si ya existía. Si ya tenías datos en una base con ese nombre, se perderán.

Al terminar, la base queda creada con 2 propietarios y 3 bienes de prueba.

### Paso 3. Crear el entorno virtual e instalar las librerías

Abre una terminal **dentro de la carpeta del proyecto** (la que contiene `app.py`). Si usas VS Code, elige **Command Prompt** como tipo de terminal.

Ejecuta los comandos **uno por uno**:

```
python -m venv venv
```
```
venv\Scripts\activate
```
```
pip install -r requirements.txt
```

Sabrás que el entorno está activo porque verás `(venv)` al inicio de la línea.

### Paso 4. Configurar la conexión

Copia la plantilla de configuración:

```
copy .env.example .env
```

Abre el archivo `.env` y edítalo:

| Variable | Qué poner |
|---|---|
| `DB_HOST` | `localhost` |
| `DB_PORT` | El puerto que anotaste en la página de inicio de WAMP: `3306` (MySQL) o `3307` (MariaDB) |
| `DB_NAME` | `inventario_educacion` (no cambiar) |
| `DB_USER` | `root` (usuario por defecto de WAMP) |
| `DB_PASSWORD` | Vacío (en WAMP `root` no tiene contraseña), salvo que le hayas puesto una |
| `SECRET_KEY` | Cualquier texto (puedes dejar el que viene) |

Ejemplo con MariaDB de WAMP:

```
DB_HOST=localhost
DB_PORT=3307
DB_NAME=inventario_educacion
DB_USER=root
DB_PASSWORD=
SECRET_KEY=cambia-esta-clave
```

### Paso 5. Ejecutar el sistema

```
python app.py
```

Abre en el navegador: **http://127.0.0.1:5000**

Para detener el programa, presiona `Ctrl + C` en la terminal.

> Cada vez que abras una terminal nueva, activa de nuevo el entorno con `venv\Scripts\activate` antes de ejecutar `python app.py`.

## 7. Cómo usar el formulario

### Registrar un propietario
1. En el recuadro **Registrar propietario** llena cédula (10 dígitos), apellidos y nombres. Cargo y teléfono son opcionales.
2. Presiona **Guardar propietario**.
3. Si todo está bien, aparece un mensaje verde. Si hay un problema (cédula inválida o repetida), aparece un mensaje rojo con el motivo.

### Registrar un bien
1. En el recuadro **Registrar bien** escribe el nombre, la ubicación, elige el estado y escribe quién registra.
2. Opcionalmente, elige el propietario en la lista **Asignar a**.
3. Presiona **Guardar bien**. El mensaje confirma el código generado, por ejemplo `BIE-000004`.

### Ver el inventario
La tabla inferior muestra todos los bienes, del más reciente al más antiguo, con su código, estado, quién lo registró y su propietario.

## 8. Pruebas sugeridas

| # | Prueba | Resultado esperado |
|---|---|---|
| 1 | Abrir la página | Se ven los dos formularios y los 3 bienes de prueba |
| 2 | Registrar propietario con cédula `1710034065` | Error: ya existe un propietario con esa cédula |
| 3 | Registrar propietario con cédula `1234567890` | Error: cédula no válida |
| 4 | Registrar propietario con una cédula real nueva | Mensaje verde de registro correcto |
| 5 | Registrar bien con nombre en minúsculas | Se guarda en MAYÚSCULAS |
| 6 | Registrar bien y asignarlo a un propietario | Aparece en la tabla con su código y su propietario |
| 7 | Registrar bien sin propietario | En la tabla aparece «—» en propietario |

Cédulas de los datos de prueba: `1710034065` y `1713175071`.

## 9. Solución de problemas

| Mensaje o problema | Causa | Solución |
|---|---|---|
| `python` no se reconoce como comando | Python no está en el PATH | Reinstalar Python marcando *Add python.exe to PATH* y reiniciar el equipo |
| `requirements.txt` no encontrado | La terminal está en otra carpeta | Usar `dir` para verificar que aparece `app.py` y entrar con `cd` a la carpeta correcta |
| Error al ejecutar `venv\Scripts\activate` | La terminal es PowerShell | Cambiar a **Command Prompt** |
| *No module named 'pymysql'* | No se instalaron las librerías o el entorno no está activo | Activar `venv` y ejecutar `pip install -r requirements.txt` |
| *Can't connect to MySQL server* | WAMP apagado o `DB_PORT` incorrecto | Poner WAMP en verde y revisar en `http://localhost` si usas el puerto `3306` (MySQL) o `3307` (MariaDB) |
| *Access denied for user 'root'* | Contraseña incorrecta | Revisar `DB_PASSWORD` (en WAMP, por defecto va vacía) |
| *Unknown database 'inventario_educacion'* | No se importó el script, o se importó en el otro motor | Importar `db/inventario_educacion_mysql.sql` en phpMyAdmin, en el mismo servidor/puerto que pusiste en `.env` |
| `http://localhost` muestra un error de **IIS** o WAMP no se pone en verde | IIS (servidor web de Windows) ocupa el puerto 80 que necesita Apache | En PowerShell **como administrador** ejecutar `iisreset /stop` y luego en WAMP **Restart All Services**. Otra opción: en el menú de WAMP, **Apache → Use a port other than 80** (ej. `8888`) y entrar a `http://localhost:8888` |
| `/phpmyadmin` da *Not Found* | En tu versión de WAMP la carpeta tiene el número de versión | Entrar a `http://localhost` y hacer clic en **phpMyAdmin** |
| Error al importar en phpMyAdmin | Se importó el script de SQL Server | Usar `inventario_educacion_mysql.sql`, no el de `_sqlserver` |
| Los códigos saltan un número (ej. `BIE-000004` → `BIE-000006`) | Un registro que falló reservó ese número | Es normal en MySQL con `AUTO_INCREMENT` |
| `Unable to copy venvlauncher.exe` | Se ejecutó `python -m venv` con el entorno activo | Ejecutar `deactivate`, borrar la carpeta `venv` y repetir el Paso 3 |

## 10. Capturas de pantalla

### Formulario y tabla de inventario
![Formulario](docs/capturas/formulario.png)

### Base de datos en phpMyAdmin
![Base de datos](docs/capturas/base_de_datos.png)

## 11. Migración de SQL Server a MySQL

El proyecto empezó en SQL Server. Para usarlo con WAMP/phpMyAdmin se hicieron estos cambios:

| SQL Server | MySQL / MariaDB |
|---|---|
| `GO`, `USE master`, `SET SINGLE_USER` | `DROP DATABASE IF EXISTS`, y `DELIMITER $$` para funciones y procedimientos |
| `INT IDENTITY(1,1)` | `INT AUTO_INCREMENT` |
| `RAISERROR(...)` | `SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = ...` |
| `SCOPE_IDENTITY()` / `@@ROWCOUNT` | `LAST_INSERT_ID()` / `IF NOT EXISTS (...)` |
| `ape + ' ' + nom` | `CONCAT(ape, ' ', nom)` |
| `LIKE '%[^0-9]%'` | `REGEXP '^[0-9]{10}$'` |
| `CHECK (dbo.fn_validar_cedula(...) = 1)` | Triggers `BEFORE INSERT/UPDATE` (MySQL no permite funciones propias en un `CHECK`) |
| `cod_bien AS (...) PERSISTED` | Lo llena `sp_registrar_bien` (MySQL no permite columnas calculadas sobre un `AUTO_INCREMENT`) |
| `EXEC dbo.sp_x ?, ?` (pyodbc) | `CALL sp_x(%s, %s)` (PyMySQL) |

---

## Trabajo en equipo con Git

```
git pull                              # Antes de empezar, trae los cambios del equipo
git add .                             # Prepara los cambios
git commit -m "Descripción del cambio"
git push                              # Sube los cambios a GitHub
```

Nunca subas el archivo `.env`: ya está excluido por el `.gitignore`.