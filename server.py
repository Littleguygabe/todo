import json
import os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

DATA = Path(os.environ.get("DATA_FILE", "data/board.json"))
PAGE = (Path(__file__).parent / "index.html").read_bytes()
MAX_BODY = 10_000_000
EMPTY = b'{"notes": [], "edges": [], "view": {"x": 0, "y": 0, "z": 1}}'


def valid(b):
    return (
        isinstance(b, dict) and isinstance(b.get("view"), dict)
        and isinstance(b.get("notes"), list) and isinstance(b.get("edges"), list)
        and all(isinstance(n, dict) and isinstance(n.get("id"), str) and isinstance(n.get("text"), str) for n in b["notes"])
        # [from, to] plus optional end positions: [from, to, fromEnd, toEnd]
        and all(isinstance(e, list) and 2 <= len(e) <= 4 and all(isinstance(i, str) for i in e[:2]) for e in b["edges"])
    )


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
        else:
            self.send(404, b"{}")

    def do_PUT(self):
        length = int(self.headers.get("Content-Length") or 0)
        if self.path != "/api/board" or not 0 < length <= MAX_BODY:
            return self.send(400, b"{}")
        try:
            board = json.loads(self.rfile.read(length))
        except ValueError:
            return self.send(400, b"{}")
        if not valid(board):
            return self.send(400, b"{}")
        DATA.parent.mkdir(parents=True, exist_ok=True)
        tmp = DATA.with_suffix(".tmp")
        tmp.write_text(json.dumps(board))
        tmp.replace(DATA)  # atomic swap so a crash mid-write never corrupts the board
        self.send(200, b"{}")

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    assert valid(json.loads(EMPTY)) and not valid({"notes": [{"id": 1}], "edges": [], "view": {}}) and not valid([])
    assert valid({"notes": [], "edges": [["a", "b", None, {"s": "l", "t": 0.5}]], "view": {}})
    assert not valid({"notes": [], "edges": [["a"]], "view": {}})
    port = int(os.environ.get("PORT", 8000))
    print(f"Board on http://localhost:{port}", flush=True)
    ThreadingHTTPServer(("0.0.0.0", port), Handler).serve_forever()
