import json
import os
import re
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

DATA = Path(os.environ.get("DATA_FILE", "data/board.json"))
ACTIVE = DATA.with_name("active.json")  # which open window (Docker page or Mac app) has the board; next to it, so both see it
PAGE = (Path(__file__).parent / "index.html").read_bytes()
MAX_BODY = 10_000_000
VENDOR = Path(__file__).parent / "vendor"  # marked and the Inter font, kept here so the board works offline
TYPES = {".js": "text/javascript", ".css": "text/css", ".woff2": "font/woff2"}
EMPTY = b'{"notes": [], "edges": [], "view": {"x": 0, "y": 0, "z": 1}}'


def valid(b):
    return (
        isinstance(b, dict) and isinstance(b.get("view"), dict)
        and isinstance(b.get("notes"), list) and isinstance(b.get("edges"), list)
        and all(isinstance(n, dict) and isinstance(n.get("id"), str) and isinstance(n.get("text"), str) for n in b["notes"])
        # [from, to] plus optional end positions: [from, to, fromEnd, toEnd]
        and all(isinstance(e, list) and 2 <= len(e) <= 4 and all(isinstance(i, str) for i in e[:2]) for e in b["edges"])
    )


def valid_active(a):
    return isinstance(a, dict) and isinstance(a.get("id"), str) and len(a["id"]) <= 64 and a.get("where") in ("app", "browser")


class Handler(BaseHTTPRequestHandler):
    def send(self, code, body, ctype="application/json"):
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path == "/":
            self.send(200, PAGE, "text/html; charset=utf-8")
        elif self.path == "/api/board":
            self.send(200, DATA.read_bytes() if DATA.exists() else EMPTY)
        elif self.path == "/api/active":
            self.send(200, ACTIVE.read_bytes() if ACTIVE.exists() else b"{}")
        elif re.fullmatch(r"/vendor/[\w.-]+", self.path) and (f := VENDOR / self.path[8:]).suffix in TYPES and f.is_file():
            self.send(200, f.read_bytes(), TYPES[f.suffix])  # a bare file name: no / or .. can leave vendor/
        else:
            self.send(404, b"{}")

    def do_PUT(self):
        length = int(self.headers.get("Content-Length") or 0)
        target, check = {"/api/board": (DATA, valid), "/api/active": (ACTIVE, valid_active)}.get(self.path, (None, None))
        if not target or not 0 < length <= MAX_BODY:
            return self.send(400, b"{}")
        try:
            body = json.loads(self.rfile.read(length))
        except ValueError:
            return self.send(400, b"{}")
        if not check(body):
            return self.send(400, b"{}")
        if target == DATA and ACTIVE.exists() and json.loads(ACTIVE.read_text()).get("id") != self.headers.get("X-Window"):
            return self.send(409, b"{}")  # another window has the board: a late save from this one must not overwrite it
        target.parent.mkdir(parents=True, exist_ok=True)
        tmp = target.with_suffix(".tmp")
        tmp.write_text(json.dumps(body))
        tmp.replace(target)  # atomic swap so a crash mid-write never corrupts the board
        self.send(200, b"{}")

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    assert valid(json.loads(EMPTY)) and not valid({"notes": [{"id": 1}], "edges": [], "view": {}}) and not valid([])
    assert valid({"notes": [], "edges": [["a", "b", None, {"s": "l", "t": 0.5}]], "view": {}})
    assert not valid({"notes": [], "edges": [["a"]], "view": {}})
    assert valid_active({"id": "x", "where": "app"}) and not valid_active({"id": "x", "where": "elsewhere"}) and not valid_active({"id": 1, "where": "app"})
    # Docker needs 0.0.0.0 inside the container; the Mac app passes HOST=127.0.0.1 and PORT=0 (any free port)
    server = ThreadingHTTPServer((os.environ.get("HOST", "0.0.0.0"), int(os.environ.get("PORT", 8000))), Handler)
    print(f"Board on http://localhost:{server.server_address[1]}", flush=True)  # the Mac app reads the port from this line
    server.serve_forever()
