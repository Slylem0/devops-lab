#!/usr/bin/env python3
"""Servicio pequeño que informa la salud del servidor en /health."""
import json
import os
import shutil
from http.server import BaseHTTPRequestHandler, HTTPServer


class ServerHealth:
    """Reúne las métricas del servidor."""

    def __init__(self, max_disk_percent: float = 90.0) -> None:
        self.max_disk_percent = max_disk_percent

    def disk_percent(self) -> float:
        usage = shutil.disk_usage("/")
        return round(usage.used / usage.total * 100, 1)

    def report(self) -> dict:
        disk = self.disk_percent()
        return {
            "status": "ok" if disk < self.max_disk_percent else "disk_full",
            "disk_percent": disk,
            "load_1m": round(os.getloadavg()[0], 2),
        }


class Handler(BaseHTTPRequestHandler):
    health = ServerHealth()

    def do_GET(self) -> None:
        if self.path != "/health":
            self.send_error(404)
            return
        report = self.health.report()
        body = json.dumps(report).encode()
        self.send_response(200 if report["status"] == "ok" else 503)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


if __name__ == "__main__":
    HTTPServer(("127.0.0.1", int(os.environ.get("PORT", "9000"))), Handler).serve_forever()
