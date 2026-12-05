Integrantes: Jean Moreno, Erick Guillen

# Inventario Educación

Sistema web para registrar y consultar los **bienes** de una institución educativa y los **propietarios** a quienes se asignan. Está hecho con **Python (Flask)** y una base de datos **SQL Server**.

## Datos del proyecto


| **Repositorio** | https://github.com/JeanMoreno16/inventario-educacion |

---

## Contenido

(#1-qué-hace-el-sistema)
(#2-tecnologías-usadas)
(#3-estructura-del-proyecto)
(#4-modelo-de-la-base-de-datos)
(#5-requisitos-previos)
(#6-instalación-paso-a-paso)
(#7-cómo-usar-el-formulario)
(#8-pruebas-sugeridas)
(#9-solución-de-problemas)
(#10-capturas-de-pantalla)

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
| **SQL Server** | Base de datos donde se guardan los datos |
| **Python 3.10+** | Lenguaje del programa |
| **Flask** | Convierte el programa en una página web |
| **pyodbc** | Conexión entre Python y SQL Server |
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
│   └── inventario_educacion.sql    # Script que crea la base de datos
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
| `cod_bien` | Columna calculada | Código automático: `BIE-000001` |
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
| `sp_registrar_propietario` | Procedimiento que registra un propietario |
| `sp_registrar_bien` | Procedimiento que registra un bien |
| `sp_asignar_bien` | Procedimiento que asigna o reasigna un bien |
| `vw_inventario` | Vista que une bienes con sus propietarios |

## 5. Requisitos previos

Antes de instalar, comprueba que tienes:

- [ ] **Windows 10 u 11**
- [ ] **SQL Server** (Express o Developer) y **SSMS**
- [ ] **Python 3.10 o superior** (en la instalación, marcar *"Add python.exe to PATH"*)
- [ ] **Git**
- [ ] **ODBC Driver 17 o 18 for SQL Server** (descarga gratuita de Microsoft)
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

1. Abre **SSMS** y conéctate a tu servidor. **Anota el nombre del servidor** (campo *Server name*), por ejemplo `localhost\SQLEXPRESS`.
2. Menú **Archivo → Abrir → Archivo** y elige `db/inventario_educacion.sql`.
3. Presiona **F5**.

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
| `DB_SERVER` | El nombre de **tu** servidor SQL (el que anotaste en SSMS) |
| `DB_NAME` | `inventario_educacion` (no cambiar) |
| `DB_DRIVER` | `ODBC Driver 17 for SQL Server` o `ODBC Driver 18 for SQL Server`, según el que tengas instalado |
| `DB_USER` y `DB_PASSWORD` | **Déjalos vacíos** si en SSMS entras con *Autenticación de Windows*. Si entras con usuario y contraseña de SQL Server, escríbelos aquí |
| `SECRET_KEY` | Cualquier texto (puedes dejar el que viene) |

Ejemplo con Autenticación de Windows:

```
DB_SERVER=localhost\SQLEXPRESS
DB_NAME=inventario_educacion
DB_DRIVER=ODBC Driver 17 for SQL Server
DB_USER=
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
| *Data source name not found* | Falta el driver ODBC o `DB_DRIVER` no coincide | Instalar *ODBC Driver 18 for SQL Server* y poner ese nombre en `DB_DRIVER` |
| *No se pudo conectar a la base de datos* | `DB_SERVER` incorrecto o SQL Server apagado | Copiar exactamente el nombre de *Server name* de SSMS y verificar que el servicio de SQL Server esté iniciado |
| *Login failed for user* | Credenciales incorrectas | Revisar `DB_USER` y `DB_PASSWORD`, o dejarlos vacíos para usar Autenticación de Windows |
| *Cannot open database "inventario_educacion"* | No se ejecutó el script de la base | Ejecutar `db/inventario_educacion.sql` en SSMS |
| `Unable to copy venvlauncher.exe` | Se ejecutó `python -m venv` con el entorno activo | Ejecutar `deactivate`, borrar la carpeta `venv` y repetir el Paso 3 |

## 10. Capturas de pantalla

### Formulario y tabla de inventario
![Formulario](docs/capturas/formulario.png)

### Base de datos en SSMS
![Base de datos](docs/capturas/base_de_datos.png)

---

## Trabajo en equipo con Git

```
git pull                              # Antes de empezar, trae los cambios del equipo
git add .                             # Prepara los cambios
git commit -m "Descripción del cambio"
git push                              # Sube los cambios a GitHub
```

Nunca subas el archivo `.env`: ya está excluido por el `.gitignore`.