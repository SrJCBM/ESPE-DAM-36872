"""Local REST API for the cafeteria exercise."""
import argparse
import hmac
import json
import logging
import os
import secrets
import sqlite3
from contextlib import closing
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
from urllib.parse import urlsplit

CATALOG = {
    "latte": {
        "name": "Café latte",
        "description": "Espresso con leche y espuma",
        "detail_description": (
            "Un espresso mezclado con leche caliente y coronado con una capa fina de espuma. "
            "La leche suaviza el sabor del café y le da una textura cremosa."
        ),
        "price": 250,
    },
    "moka": {
        "name": "Café moka",
        "description": "Espresso, chocolate y leche",
        "detail_description": (
            "Un espresso con leche y chocolate. El cacao aporta un toque dulce que equilibra "
            "la intensidad del café y deja un sabor más marcado a chocolate al final."
        ),
        "price": 300,
    },
    "te": {
        "name": "Té de frutos rojos",
        "description": "Infusión caliente",
        "detail_description": (
            "Una infusión caliente con aroma a frutos rojos y un sabor ligeramente ácido. "
            "Se sirve caliente para que se aprecie mejor su aroma."
        ),
        "price": 175,
    },
    "croissant": {
        "name": "Croissant",
        "description": "Hojaldre de mantequilla",
        "detail_description": (
            "Un croissant de mantequilla con una corteza dorada y crujiente. "
            "Al partirlo se distinguen las capas del hojaldre y el interior suave."
        ),
        "price": 185,
    },
}
STATES = ("Registrado", "En preparación", "Listo", "Entregado")
USERS = {"cliente": ("Cafe2026", "customer"), "cocina": ("Cocina2026", "staff")}


class ApiError(Exception):
    def __init__(self, status, message):
        self.status, self.message = status, message


class Cafeteria(HTTPServer):
    def __init__(self, address, database, send_push=None, *, users=None):
        super().__init__(address, Handler)
        self.database = database
        self.send_push = send_push
        self.sessions = {}
        self.users = USERS if users is None else users
        with closing(sqlite3.connect(database)) as db, db:
            db.executescript("""
                CREATE TABLE IF NOT EXISTS orders (
                    id INTEGER PRIMARY KEY, owner TEXT NOT NULL, items TEXT NOT NULL,
                    total INTEGER NOT NULL, stage INTEGER NOT NULL
                );
                CREATE TABLE IF NOT EXISTS devices (
                    token TEXT PRIMARY KEY, owner TEXT NOT NULL
                );
            """)

    def notify(self, db, owner, order):
        if not self.send_push:
            return "disabled"
        tokens = db.execute("SELECT token FROM devices WHERE owner = ?", (owner,)).fetchall()
        if not tokens:
            return "no_device"
        sent = 0
        for (token,) in tokens:
            try:
                self.send_push(token, order)
                sent += 1
            except Exception as error:
                logging.warning("FCM falló para el pedido %s (%s)", order["id"], type(error).__name__)
        return "accepted" if sent == len(tokens) else "partial" if sent else "failed"


def order_json(row):
    identifier, owner, items, total, stage = row
    return {"id": identifier, "owner": owner, "items": json.loads(items), "total": total,
            "stage": stage, "status": STATES[stage]}


class Handler(BaseHTTPRequestHandler):
    def body(self):
        size = int(self.headers.get("Content-Length", "0"))
        if not 0 < size <= 16384:
            raise ApiError(400, "Tamaño de solicitud inválido.")
        value = json.loads(self.rfile.read(size))
        if not isinstance(value, dict):
            raise ApiError(400, "Se esperaba un objeto JSON.")
        return value

    def route(self, db):
        path = urlsplit(self.path).path
        method = self.command
        if (method, path) == ("GET", "/health"):
            return 200, {"ok": True, "fcm": self.server.send_push is not None}
        if (method, path) == ("POST", "/login"):
            payload = self.body()
            username, password = payload.get("username"), payload.get("password")
            if not isinstance(username, str) or not isinstance(password, str):
                raise ApiError(400, "Se requiere usuario y contraseña.")
            expected, role = self.server.users.get(username, ("", ""))
            if not role or not hmac.compare_digest(password.encode(), expected.encode()):
                raise ApiError(401, "Usuario o contraseña incorrectos.")
            token = secrets.token_urlsafe(32)
            self.server.sessions[token] = (username, role)
            return 200, {"token": token, "role": role}

        header = self.headers.get("Authorization", "")
        session = header[7:] if header.startswith("Bearer ") else ""
        if session not in self.server.sessions:
            raise ApiError(401, "Inicia sesión para continuar.")
        username, role = self.server.sessions[session]

        if (method, path) == ("POST", "/logout"):
            token = self.body().get("token")
            if isinstance(token, str):
                db.execute("DELETE FROM devices WHERE token = ? AND owner = ?", (token, username))
            del self.server.sessions[session]
            return 200, {"ok": True}
        if (method, path) == ("PUT", "/devices"):
            if role != "customer":
                raise ApiError(403, "Solo los clientes registran dispositivos.")
            payload = self.body()
            token, previous = payload.get("token"), payload.get("previous")
            if not isinstance(token, str) or not 1 <= len(token) <= 4096:
                raise ApiError(400, "Token de dispositivo inválido.")
            if isinstance(previous, str):
                db.execute("DELETE FROM devices WHERE token = ? AND owner = ?", (previous, username))
            db.execute("INSERT OR REPLACE INTO devices VALUES (?, ?)", (token, username))
            return 200, {"ok": True}
        if (method, path) == ("GET", "/products"):
            return 200, {"products": [dict(product, id=key) for key, product in CATALOG.items()]}
        if (method, path) == ("GET", "/orders"):
            if role == "staff":
                rows = db.execute("SELECT * FROM orders ORDER BY id DESC")
            else:
                rows = db.execute("SELECT * FROM orders WHERE owner = ? ORDER BY id DESC", (username,))
            return 200, {"orders": [order_json(row) for row in rows]}
        if (method, path) == ("POST", "/orders"):
            if role != "customer":
                raise ApiError(403, "Solo los clientes registran pedidos.")
            cart = self.body().get("items")
            if not isinstance(cart, dict) or not cart:
                raise ApiError(400, "Agrega al menos un producto al pedido.")
            items, total = [], 0
            for key, quantity in cart.items():
                product = CATALOG.get(key)
                if not product or type(quantity) is not int or not 1 <= quantity <= 20:
                    raise ApiError(400, "Producto o cantidad inválida.")
                items.append({"name": product["name"], "quantity": quantity})
                total += product["price"] * quantity
            values = (username, json.dumps(items), total, 0)
            cursor = db.execute("INSERT INTO orders (owner, items, total, stage) VALUES (?, ?, ?, ?)", values)
            order = order_json((cursor.lastrowid, *values))
            db.commit()
            return 201, {"order": order, "push": self.server.notify(db, username, order)}
        parts = path.strip("/").split("/")
        if method == "PATCH" and len(parts) == 3 and parts[0] == "orders" and parts[2] == "status":
            if role != "staff":
                raise ApiError(403, "Solo cocina puede cambiar el estado.")
            if not parts[1].isdecimal() or len(parts[1]) > 18:
                raise ApiError(404, "Pedido no encontrado.")
            identifier = int(parts[1])
            row = db.execute("SELECT * FROM orders WHERE id = ?", (identifier,)).fetchone()
            if row is None:
                raise ApiError(404, "Pedido no encontrado.")
            next_stage = self.body().get("stage")
            if type(next_stage) is not int or next_stage != row[4] + 1 or next_stage >= len(STATES):
                raise ApiError(409, "Actualiza la lista y elige el estado siguiente.")
            db.execute("UPDATE orders SET stage = ? WHERE id = ?", (next_stage, identifier))
            order = order_json((*row[:4], next_stage))
            db.commit()
            return 200, {"order": order, "push": self.server.notify(db, row[1], order)}
        raise ApiError(404, "Ruta no encontrada.")

    def respond(self):
        try:
            with closing(sqlite3.connect(self.server.database)) as db, db:
                status, data = self.route(db)
        except ApiError as error:
            status, data = error.status, {"error": error.message}
        except (ValueError, UnicodeError):
            status, data = 400, {"error": "Solicitud JSON inválida."}
        payload = json.dumps(data, ensure_ascii=False).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)

    do_GET = do_POST = do_PUT = do_PATCH = respond


def configured_users(*, require_passwords=False):
    users = {}
    for name, (default_password, role) in USERS.items():
        key = f"CAFETERIA_{name.upper()}_PASSWORD"
        password = os.environ.get(key)
        if require_passwords and (
            not password or len(password) < 12 or password == default_password
        ):
            raise ValueError(f"Configura {key} con una contraseña de al menos 12 caracteres.")
        users[name] = (password or default_password, role)
    return users


def firebase_sender():
    import firebase_admin
    from firebase_admin import credentials, messaging
    from google.auth.exceptions import DefaultCredentialsError

    credential = credentials.ApplicationDefault()
    try:
        credential.get_credential()
        app = firebase_admin.initialize_app(credential, options={"httpTimeout": 8})
        if not app.project_id:
            raise RuntimeError("Configura el ID del proyecto Firebase con GOOGLE_CLOUD_PROJECT.")
    except DefaultCredentialsError as error:
        raise RuntimeError(
            "Firebase requiere credenciales de aplicación predeterminadas. "
            "Configura la identidad del servidor o la ruta en GOOGLE_APPLICATION_CREDENTIALS."
        ) from error

    def send(token, order):
        return messaging.send(messaging.Message(
            token=token,
            notification=messaging.Notification(
                title="Pedido registrado" if order["stage"] == 0 else "Pedido actualizado",
                body=f'Pedido #{order["id"]} · {order["status"]}',
            ),
            data={"order_id": str(order["id"]), "stage": str(order["stage"])},
            android=messaging.AndroidConfig(priority="high"),
        ), app=app)

    return send


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=8765)
    parser.add_argument("--db", type=Path, default=Path(__file__).with_name("cafeteria.sqlite3"))
    parser.add_argument("--fcm", action="store_true", help="activa FCM con las credenciales predeterminadas del servidor")
    parser.add_argument(
        "--require-demo-passwords", action="store_true",
        help="exige contraseñas configuradas para los perfiles de la demostración",
    )
    args = parser.parse_args()
    try:
        users = configured_users(require_passwords=args.require_demo_passwords)
    except ValueError as error:
        parser.error(str(error))
    try:
        sender = firebase_sender() if args.fcm or os.environ.get("GOOGLE_APPLICATION_CREDENTIALS") else None
    except ImportError:
        parser.error("Instala las dependencias de server/requirements.txt para activar Firebase.")
    except RuntimeError as error:
        parser.error(str(error))
    with Cafeteria((args.host, args.port), args.db, sender, users=users) as server:
        print(f"API en http://{args.host}:{server.server_port}. FCM {'activo' if sender else 'desactivado'}.", flush=True)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass
