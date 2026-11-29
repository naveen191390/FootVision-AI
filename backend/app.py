
from flask import Flask, jsonify, request
from flask_cors import CORS
from werkzeug.utils import secure_filename
from player_performance import analyze_performance
import os

app = Flask(__name__)
CORS(app)

# Configuration
UPLOAD_FOLDER = "uploads"
ALLOWED_EXTENSIONS = {"mp4", "mov", "avi", "mkv"}

app.config["UPLOAD_FOLDER"] = UPLOAD_FOLDER
app.config["MAX_CONTENT_LENGTH"] = 500 * 1024 * 1024

# Create uploads folder automatically
os.makedirs(UPLOAD_FOLDER, exist_ok=True)


def allowed_file(filename):
    return (
        "." in filename
        and filename.rsplit(".", 1)[1].lower() in ALLOWED_EXTENSIONS
    )


# Home API
@app.route("/", methods=["GET"])
def home():
    return jsonify({
        "message": "Welcome to FootVision AI Backend!",
        "status": "Running"
    })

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


# Health check API
@app.route("/api/health", methods=["GET"])
def health():
    return jsonify({
        "status": "success",
        "message": "FootVision AI backend is working"
    })


# Video upload API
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

    filepath = os.path.join(UPLOAD_FOLDER, filename)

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


if __name__ == "__main__":
    app.run(host="127.0.0.1", port=5000, debug=True)
