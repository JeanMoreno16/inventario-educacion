import os
import re
from functools import wraps

import pymysql
from dotenv import load_dotenv
from flask import Flask, flash, redirect, render_template, request, session, url_for
from werkzeug.security import check_password_hash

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
        "UQ_propietario_ced": "Ya existe un trabajador con esa cédula.",
        "CK_propietario_tel": "El teléfono solo puede tener números.",
        "CK_bienes_estado": "Estado no permitido.",
        "CK_bienes_nom_mayus": "El nombre del bien debe estar en mayúsculas.",
        "FK_bienes_propietario": "El trabajador seleccionado no existe.",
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


def consultar(sql, params=None):
    with get_conn() as conn, conn.cursor() as cur:
        cur.execute(sql, params)
        return cur.fetchall()


# ---------------------------------------------------------------------
# Login
# ---------------------------------------------------------------------
def login_requerido(vista):
    """Si no hay sesión iniciada, manda al usuario al login."""
    @wraps(vista)
    def envoltura(*args, **kwargs):
        if "usuario" not in session:
            return redirect(url_for("login"))
        return vista(*args, **kwargs)
    return envoltura


@app.route("/login", methods=["GET", "POST"])
def login():
    if "usuario" in session:
        return redirect(url_for("dashboard"))

    if request.method == "POST":
        usu = request.form["usu"].strip()
        cla = request.form["cla"]
        try:
            filas = consultar(
                "SELECT usu_usuario, cla_usuario, nom_usuario "
                "FROM tbl_usuario WHERE usu_usuario = %s",
                (usu,),
            )
        except pymysql.Error as e:
            flash("No se pudo conectar a la base de datos: " + mensaje_error(e), "error")
            return render_template("login.html", usu=usu)

        if filas and check_password_hash(filas[0]["cla_usuario"], cla):
            session.clear()
            session["usuario"] = filas[0]["usu_usuario"]
            session["nombre"] = filas[0]["nom_usuario"]
            flash(f"Bienvenido, {filas[0]['nom_usuario']}.", "ok")
            return redirect(url_for("dashboard"))

        flash("Usuario o contraseña incorrectos.", "error")
        return render_template("login.html", usu=usu)

    return render_template("login.html")


@app.route("/logout")
def logout():
    session.clear()
    flash("Cerraste sesión.", "ok")
    return redirect(url_for("login"))


# ---------------------------------------------------------------------
# Dashboard
# ---------------------------------------------------------------------
@app.route("/")
@login_requerido
def dashboard():
    return render_template("dashboard.html")


# ---------------------------------------------------------------------
# Registro de trabajadores (tabla tbl_propietario_educacion)
# ---------------------------------------------------------------------
@app.route("/trabajadores", methods=["GET", "POST"])
@login_requerido
def trabajadores():
    if request.method == "POST":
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
            flash("Trabajador registrado correctamente.", "ok")
        except pymysql.Error as e:
            flash(mensaje_error(e), "error")
        return redirect(url_for("trabajadores"))

    lista, error = [], None
    try:
        lista = consultar(
            "SELECT * FROM tbl_propietario_educacion ORDER BY ape_propietario"
        )
    except pymysql.Error as e:
        error = "No se pudo conectar a la base de datos: " + mensaje_error(e)
    return render_template("trabajadores.html", trabajadores=lista, error=error)


# ---------------------------------------------------------------------
# Inventario (tabla tbl_bienes)
# ---------------------------------------------------------------------
@app.route("/inventario", methods=["GET", "POST"])
@login_requerido
def inventario():
    if request.method == "POST":
        f = request.form
        try:
            fila = ejecutar_sp(
                "CALL sp_registrar_bien(%s, %s, %s, %s, %s)",
                (
                    f["nom"].strip(),
                    f["ubi"].strip(),
                    f["est"],
                    session["usuario"],  # quién registra = usuario que inició sesión
                    f.get("pro") or None,
                ),
            )
            flash(f"Bien registrado con código {fila['cod_bien']}.", "ok")
        except pymysql.Error as e:
            flash(mensaje_error(e), "error")
        return redirect(url_for("inventario"))

    trabajadores_lista, bienes, error = [], [], None
    try:
        trabajadores_lista = consultar(
            "SELECT ced_propietario, "
            "CONCAT(ape_propietario, ' ', nom_propietario) AS nombre "
            "FROM tbl_propietario_educacion ORDER BY ape_propietario"
        )
        bienes = consultar("SELECT * FROM vw_inventario ORDER BY id_bien DESC")
    except pymysql.Error as e:
        error = "No se pudo conectar a la base de datos: " + mensaje_error(e)
    return render_template(
        "inventario.html", trabajadores=trabajadores_lista, bienes=bienes, error=error
    )


if __name__ == "__main__":
    app.run(debug=True, port=int(os.getenv("PORT") or 5000))
