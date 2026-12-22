"""INTENTIONALLY VULNERABLE demo code. Do not use in production."""
import hashlib
import sqlite3
import subprocess

import yaml
from flask import Flask, request

app = Flask(__name__)
DB_PASSWORD = "Sup3rS3cretPassw0rd!"          # hard-coded password


@app.route("/user")
def get_user():
    name = request.args.get("name")
    conn = sqlite3.connect("app.db")
    # SQL injection: string concatenation
    return str(conn.execute("SELECT * FROM users WHERE name = '" + name + "'").fetchall())


@app.route("/ping")
def ping():
    host = request.args.get("host")
    return subprocess.check_output("ping -c 1 " + host, shell=True)   # command injection


@app.route("/load", methods=["POST"])
def load():
    return str(yaml.load(request.data))        # unsafe deserialization


@app.route("/eval")
def run():
    return str(eval(request.args.get("expr")))  # code injection


def weak_hash(pw):
    return hashlib.md5(pw.encode()).hexdigest()  # weak hash


if __name__ == "__main__":
    app.run(debug=True, host="0.0.0.0")          # debug mode exposed
