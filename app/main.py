"""
Tiny Hello World REST API for CI/CD Homework.
Built with Flask for simplicity.
"""
from flask import Flask, jsonify

app = Flask(__name__)


@app.route("/", methods=["GET"])
def hello():
    """Root endpoint returning a greeting message."""
    return jsonify({"message": "Hello, CI/CD!"}), 200


@app.route("/health", methods=["GET"])
def health():
    """Health check endpoint for Kubernetes probes."""
    return jsonify({"status": "ok"}), 200


if __name__ == "__main__":
    # Listen on all interfaces, port 8080
    app.run(host="0.0.0.0", port=8080)
