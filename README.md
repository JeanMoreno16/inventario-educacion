# Inventario Educación

Formulario web (Flask + SQL Server) para registrar propietarios y bienes.

## Requisitos
- Python 3.10 o superior
- SQL Server con la base creada (ejecutar `db/inventario_educacion.sql` en SSMS)
- ODBC Driver 17 o 18 for SQL Server

## Instalación
```bash
python -m venv venv
venv\Scripts\activate
pip install -r requirements.txt
copy .env.example .env
```
Edita `.env` con el nombre de tu servidor (lo ves en SSMS al conectarte).

## Ejecutar
```bash
python app.py
```
Abre http://127.0.0.1:5000
