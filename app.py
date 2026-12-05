import os
import re

import pyodbc
from dotenv import load_dotenv
from flask import Flask, flash, redirect, render_template, request, url_for

load_dotenv()

app = Flask(__name__)
app.secret_key = os.getenv("SECRET_KEY", "cambia-esta-clave")


def get_conn():
    driver = os.getenv("DB_DRIVER", "ODBC Driver 17 for SQL Server")
    server = os.getenv("DB_SERVER", r"localhost\SQLEXPRESS")
    database = os.getenv("DB_NAME", "inventario_educacion")
    user = os.getenv("DB_USER")
    password = os.getenv("DB_PASSWORD")
    # Sin usuario en .env -> Autenticación de Windows
    auth = f"UID={user};PWD={password};" if user else "Trusted_Connection=yes;"
    return pyodbc.connect(
        f"DRIVER={{{driver}}};SERVER={server};DATABASE={database};"
        f"{auth}TrustServerCertificate=yes;"
    )


def mensaje_error(e):
    texto = str(e.args[-1]) if e.args else str(e)
    conocidos = {
        "CK_propietario_ced": "La cédula no es válida.",
        "UQ_propietario_ced": "Ya existe un propietario con esa cédula.",
        "CK_propietario_correo": "El correo no tiene un formato válido.",
        "CK_propietario_tel": "El teléfono solo puede tener números.",
        "CK_bienes_estado": "Estado no permitido.",
        "FK_bienes_propietario": "El propietario seleccionado no existe.",
    }
    for clave, msg in conocidos.items():
        if clave in texto:
            return msg
    limpio = re.sub(r"\[.*?\]", "", texto).split("(")[0].strip()
    return limpio or "Error en la base de datos."


def ejecutar_sp(sql, params):
    with get_conn() as conn:
        cur = conn.cursor()
        cur.execute(sql, params)
        fila = cur.fetchone()
        conn.commit()
        return fila


@app.route("/")
def index():
    propietarios, bienes, error = [], [], None
    try:
        with get_conn() as conn:
            cur = conn.cursor()
            cur.execute(
                "SELECT ced_propietario, ape_propietario + ' ' + nom_propietario "
                "FROM tbl_propietario_educacion ORDER BY ape_propietario"
            )
            propietarios = cur.fetchall()
            cur.execute("SELECT * FROM dbo.vw_inventario ORDER BY id_bien DESC")
            bienes = cur.fetchall()
    except pyodbc.Error as e:
        error = "No se pudo conectar a la base de datos: " + mensaje_error(e)
    return render_template("index.html", propietarios=propietarios, bienes=bienes, error=error)


@app.route("/propietario", methods=["POST"])
def registrar_propietario():
    f = request.form
    try:
        ejecutar_sp(
            "EXEC dbo.sp_registrar_propietario ?, ?, ?, ?, ?",
            (
                f["ced"].strip(),
                f["ape"].strip(),
                f["nom"].strip(),
                f.get("cor", "").strip() or None,
                f.get("tel", "").strip() or None,
            ),
        )
        flash("Propietario registrado correctamente.", "ok")
    except pyodbc.Error as e:
        flash(mensaje_error(e), "error")
    return redirect(url_for("index"))


@app.route("/bien", methods=["POST"])
def registrar_bien():
    f = request.form
    try:
        fila = ejecutar_sp(
            "EXEC dbo.sp_registrar_bien ?, ?, ?, ?, ?",
            (
                f["nom"].strip(),
                f["ubi"].strip(),
                f["est"],
                f["usu"].strip(),
                f.get("pro") or None,
            ),
        )
        flash(f"Bien registrado con código {fila.cod_bien}.", "ok")
    except pyodbc.Error as e:
        flash(mensaje_error(e), "error")
    return redirect(url_for("index"))


if __name__ == "__main__":
    app.run(debug=True)
