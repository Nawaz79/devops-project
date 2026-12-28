from flask import Flask, request
import os
import psycopg2
from psycopg2.extras import RealDictCursor

app = Flask(__name__)

def get_db_connection():
    return psycopg2.connect(
        host=os.environ.get("POSTGRES_HOST", "db"),
        database=os.environ.get("POSTGRES_DB", "devopsdb"),
        user=os.environ.get("POSTGRES_USER", "devopsuser"),
        password=os.environ["POSTGRES_PASSWORD"],
        port=int(os.environ.get("POSTGRES_PORT", "5432")),
        connect_timeout=5,
    )

@app.route("/")
def home():
    return {
        "message": "Welcome to the DevOps project!",
        "service": "flask-api",
        "health": "/health",
        "database_health": "/db-health",
    }

@app.route("/health")
def health():
    return {"status": "healthy"}, 200

@app.route("/db-health")
def db_health():
    try:
        with get_db_connection() as conn:
            with conn.cursor() as cur:
                cur.execute("SELECT 1")
        return {"database": "connected"}, 200
    except Exception:
        app.logger.exception("Database health check failed")
        return {"database": "unavailable"}, 503

@app.route("/users", methods=["GET"])
def get_users():
    try:
        with get_db_connection() as conn:
            with conn.cursor(cursor_factory=RealDictCursor) as cur:
                cur.execute("SELECT id, name, email FROM users ORDER BY id")
                return cur.fetchall(), 200
    except Exception:
        app.logger.exception("Unable to retrieve users")
        return {"message": "Unable to retrieve users"}, 503

@app.route("/users", methods=["POST"])
def create_user():
    data = request.get_json(silent=True) or {}
    name, email = data.get("name"), data.get("email")
    if not name or not email:
        return {"message": "Both name and email are required"}, 400
    try:
        with get_db_connection() as conn:
            with conn.cursor() as cur:
                cur.execute(
                    "INSERT INTO users (name, email) VALUES (%s, %s) RETURNING id",
                    (name, email),
                )
                user_id = cur.fetchone()[0]
        return {"message": "User created successfully", "id": user_id,
                "name": name, "email": email}, 201
    except Exception:
        app.logger.exception("Unable to create user")
        return {"message": "Unable to create user"}, 503

@app.route("/users/<int:user_id>", methods=["PUT"])
def update_user(user_id):
    data = request.get_json(silent=True) or {}
    name, email = data.get("name"), data.get("email")
    if not name or not email:
        return {"message": "Both name and email are required"}, 400
    try:
        with get_db_connection() as conn:
            with conn.cursor() as cur:
                cur.execute(
                    "UPDATE users SET name=%s, email=%s WHERE id=%s RETURNING id",
                    (name, email, user_id),
                )
                row = cur.fetchone()
        if row is None:
            return {"message": "User not found"}, 404
        return {"message": "User updated successfully", "id": user_id,
                "name": name, "email": email}, 200
    except Exception:
        app.logger.exception("Unable to update user")
        return {"message": "Unable to update user"}, 503

@app.route("/users/<int:user_id>", methods=["DELETE"])
def delete_user(user_id):
    try:
        with get_db_connection() as conn:
            with conn.cursor() as cur:
                cur.execute(
                    "DELETE FROM users WHERE id=%s RETURNING id, name",
                    (user_id,),
                )
                row = cur.fetchone()
        if row is None:
            return {"message": "User not found"}, 404
        return {"message": "User deleted successfully", "id": row[0],
                "name": row[1]}, 200
    except Exception:
        app.logger.exception("Unable to delete user")
        return {"message": "Unable to delete user"}, 503

if __name__ == "__main__":
    # Suitable for a learning deployment. For production, use a WSGI server.
    app.run(host="0.0.0.0", port=5000)
