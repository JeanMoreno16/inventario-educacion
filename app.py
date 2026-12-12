import os
import re

import pymysql
from dotenv import load_dotenv
from flask import Flask, flash, redirect, render_template, request, url_for

load_dotenv()

app = Flask(__name__)
app.secret_key = os.getenv("SECRET_KEY", "cambia-esta-clave")


def get_conn():
    # Valores por defecto de WAMP: usuario root sin contraseña.
    # Puerto: 3306 si usas MySQL, 3307 si usas MariaDB.
    return pymysql.connect(
        host=os.getenv("DB_HOST") or "localhost",
        port=int(os.getenv("DB_PORT") or 3306),
        user=os.getenv("DB_USER") or "root",
        password=os.getenv("DB_PASSWORD") or "",
        database=os.getenv("DB_NAME") or "inventario_educacion",
        charset="utf8mb4",
        cursorclass=pymysql.cursors.DictCursor,
    )


def mensaje_error(e):
    texto = str(e.args[-1]) if e.args else str(e)
    conocidos = {
        "CK_propietario_ced": "La cédula no es válida.",
        "UQ_propietario_ced": "Ya existe un propietario con esa cédula.",
        "CK_propietario_tel": "El teléfono solo puede tener números.",
        "CK_bienes_estado": "Estado no permitido.",
        "CK_bienes_nom_mayus": "El nombre del bien debe estar en mayúsculas.",
        "FK_bienes_propietario": "El propietario seleccionado no existe.",
    }
    for clave, msg in conocidos.items():
        if clave in texto:
            return msg
    limpio = re.sub(r"`.*?`", "", texto).split("(")[0].strip()
    return limpio or "Error en la base de datos."


def ejecutar_sp(sql, params):
    with get_conn() as conn:
        with conn.cursor() as cur:
            cur.execute(sql, params)
            fila = cur.fetchone()
            while cur.nextset():  # descarta el resultado extra que deja CALL
                pass
        conn.commit()
        return fila


@app.route("/")
def index():
    propietarios, bienes, error = [], [], None
    try:
        with get_conn() as conn, conn.cursor() as cur:
            cur.execute(
                "SELECT ced_propietario, "
                "CONCAT(ape_propietario, ' ', nom_propietario) AS nombre "
                "FROM tbl_propietario_educacion ORDER BY ape_propietario"
            )
            propietarios = cur.fetchall()
            cur.execute("SELECT * FROM vw_inventario ORDER BY id_bien DESC")
            bienes = cur.fetchall()
    except pymysql.Error as e:
        error = "No se pudo conectar a la base de datos: " + mensaje_error(e)
    return render_template("index.html", propietarios=propietarios, bienes=bienes, error=error)


@app.route("/propietario", methods=["POST"])
def registrar_propietario():
    f = request.form
    try:
        ejecutar_sp(
            "CALL sp_registrar_propietario(%s, %s, %s, %s, %s)",
            (
                f["ced"].strip(),
                f["ape"].strip(),
                f["nom"].strip(),
                f.get("car", "").strip() or None,
                f.get("tel", "").strip() or None,
            ),
        )
        flash("Propietario registrado correctamente.", "ok")
    except pymysql.Error as e:
        flash(mensaje_error(e), "error")
    return redirect(url_for("index"))


@app.route("/bien", methods=["POST"])
def registrar_bien():
    f = request.form
    try:
        fila = ejecutar_sp(
            "CALL sp_registrar_bien(%s, %s, %s, %s, %s)",
            (
                f["nom"].strip(),
                f["ubi"].strip(),
                f["est"],
                f["usu"].strip(),
                f.get("pro") or None,
            ),
        )
        flash(f"Bien registrado con código {fila['cod_bien']}.", "ok")
    except pymysql.Error as e:
        flash(mensaje_error(e), "error")
    return redirect(url_for("index"))


if __name__ == "__main__":
    app.run(debug=True)
