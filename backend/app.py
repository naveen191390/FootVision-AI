
from flask import Flask, jsonify, request
from flask_cors import CORS
from werkzeug.utils import secure_filename
from werkzeug.security import generate_password_hash, check_password_hash
from player_performance import analyze_performance

import os
import sqlite3
import re

app = Flask(__name__)
CORS(app)

# ==========================================
# CONFIGURATION
# ==========================================

UPLOAD_FOLDER = "uploads"
DATABASE = "users.db"

ALLOWED_EXTENSIONS = {"mp4", "mov", "avi", "mkv"}

app.config["UPLOAD_FOLDER"] = UPLOAD_FOLDER
app.config["MAX_CONTENT_LENGTH"] = 500 * 1024 * 1024

os.makedirs(UPLOAD_FOLDER, exist_ok=True)


# ==========================================
# DATABASE CONNECTION
# ==========================================

def get_db_connection():
    connection = sqlite3.connect(DATABASE)
    connection.row_factory = sqlite3.Row
    return connection


# ==========================================
# DATABASE INITIALIZATION
# ==========================================

def initialize_database():

    connection = get_db_connection()

    connection.execute("""
        CREATE TABLE IF NOT EXISTS users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            email TEXT NOT NULL UNIQUE,
            password TEXT NOT NULL,
            created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        )
    """)

    connection.commit()
    connection.close()


initialize_database()


# ==========================================
# HELPER FUNCTIONS
# ==========================================

def allowed_file(filename):

    return (
        "." in filename
        and filename.rsplit(".", 1)[1].lower() in ALLOWED_EXTENSIONS
    )


# ==========================================
# HOME API
# ==========================================

@app.route("/", methods=["GET"])
def home():

    return jsonify({
        "message": "Welcome to FootVision AI Backend!",
        "status": "Running"
    })


# ==========================================
# USER REGISTRATION API
# ==========================================

@app.route("/api/register", methods=["POST"])
def register_user():

    data = request.get_json(silent=True) or {}

    name = str(data.get("name", "")).strip()
    email = str(data.get("email", "")).strip().lower()
    password = data.get("password", "")

    # Empty field validation
    if not name or not email or not password:
        return jsonify({
            "status": "error",
            "message": "All fields are required"
        }), 400

    # Email validation
    email_pattern = r"^[^@\s]+@[^@\s]+\.[^@\s]+$"

    if not re.match(email_pattern, email):
        return jsonify({
            "status": "error",
            "message": "Please enter a valid email address"
        }), 400

    # Password validation
    if not isinstance(password, str) or len(password) < 6:
        return jsonify({
            "status": "error",
            "message": "Password must contain at least 6 characters"
        }), 400

    # Hash password
    hashed_password = generate_password_hash(password)

    connection = get_db_connection()

    try:

        connection.execute(
            """
            INSERT INTO users (name, email, password)
            VALUES (?, ?, ?)
            """,
            (name, email, hashed_password)
        )

        connection.commit()

        return jsonify({
            "status": "success",
            "message": "Account created successfully"
        }), 201

    except sqlite3.IntegrityError:

        return jsonify({
            "status": "error",
            "message": "This email is already registered"
        }), 409

    except Exception:

        app.logger.exception("Registration failed")

        return jsonify({
            "status": "error",
            "message": "Registration failed. Please try again."
        }), 500

    finally:
        connection.close()


# ==========================================
# USER LOGIN API
# ==========================================

@app.route("/api/login", methods=["POST"])
def login_user():

    data = request.get_json(silent=True) or {}

    email = str(data.get("email", "")).strip().lower()
    password = data.get("password", "")

    # Empty field validation
    if not email or not password:
        return jsonify({
            "status": "error",
            "message": "Email and password are required"
        }), 400

    if not isinstance(password, str):
        return jsonify({
            "status": "error",
            "message": "Invalid password"
        }), 400

    connection = get_db_connection()

    try:

        user = connection.execute(
            "SELECT * FROM users WHERE email = ?",
            (email,)
        ).fetchone()

        # Check user exists
        if user is None:
            return jsonify({
                "status": "error",
                "message": "Account not found. Please register first."
            }), 404

        # Verify password
        if not check_password_hash(user["password"], password):
            return jsonify({
                "status": "error",
                "message": "Incorrect password"
            }), 401

        return jsonify({
            "status": "success",
            "message": "Login successful",
            "user": {
                "id": user["id"],
                "name": user["name"],
                "email": user["email"]
            }
        }), 200

    except Exception:

        app.logger.exception("Login failed")

        return jsonify({
            "status": "error",
            "message": "Login failed. Please try again."
        }), 500

    finally:
        connection.close()


# ==========================================
# HEALTH CHECK API
# ==========================================

@app.route("/api/health", methods=["GET"])
def health():

    return jsonify({
        "status": "success",
        "message": "FootVision AI backend is working"
    })


# ==========================================
# VIDEO UPLOAD API
# ==========================================

@app.route("/api/upload", methods=["POST"])
def upload_video():

    if "video" not in request.files:
        return jsonify({
            "status": "error",
            "message": "No video file provided"
        }), 400

    video = request.files["video"]

    if video.filename == "":
        return jsonify({
            "status": "error",
            "message": "No video selected"
        }), 400

    if not allowed_file(video.filename):
        return jsonify({
            "status": "error",
            "message": "Unsupported video format"
        }), 400

    filename = secure_filename(video.filename)

    if not filename:
        return jsonify({
            "status": "error",
            "message": "Invalid filename"
        }), 400

    filepath = os.path.join(
        app.config["UPLOAD_FOLDER"],
        filename
    )

    if os.path.exists(filepath):
        return jsonify({
            "status": "error",
            "message": "A file with this name already exists"
        }), 409

    video.save(filepath)

    return jsonify({
        "status": "success",
        "message": "Video uploaded successfully",
        "filename": filename
    }), 201


# ==========================================
# VIDEO ANALYSIS API
# ==========================================

@app.route("/api/analyze", methods=["POST"])
def analyze_video():

    data = request.get_json(silent=True) or {}
    filename = data.get("filename", "")

    if not filename:
        return jsonify({
            "status": "error",
            "message": "Video filename is required"
        }), 400

    if os.path.basename(filename) != filename:
        return jsonify({
            "status": "error",
            "message": "Invalid filename"
        }), 400

    video_path = os.path.join(
        app.config["UPLOAD_FOLDER"],
        filename
    )

    if not os.path.isfile(video_path):
        return jsonify({
            "status": "error",
            "message": "Video not found"
        }), 404

    try:

        results = analyze_performance(video_path)

        return jsonify({
            "status": "success",
            "message": "Video analysis completed",
            "results": results
        }), 200

    except Exception as e:

        app.logger.exception("Video analysis failed")

        return jsonify({
            "status": "error",
            "message": "Video analysis failed",
            "details": str(e)
        }), 500


# ==========================================
# RUN SERVER
# ==========================================

if __name__ == "__main__":

    app.run(
        host="127.0.0.1",
        port=5000,
        debug=True
    )
