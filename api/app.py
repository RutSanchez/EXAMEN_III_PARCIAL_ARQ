import os
import socket

import redis
from flask import Flask, jsonify

app = Flask(__name__)

r = redis.Redis(
    host=os.getenv("REDIS_HOST", "redis"),
    port=6379,
    password=os.getenv("REDIS_PASSWORD"),
    decode_responses=True,
)


@app.route("/")
def index():
    visitas = r.incr("visitas")
    return jsonify(hostname=socket.gethostname(), visitas=visitas)


@app.route("/health")
def health():
    return "ok", 200
