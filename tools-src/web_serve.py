"""Serves the browser version on this computer only. Run: python3 tools-src/web_serve.py [port] [folder]"""
import sys
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

port = int(sys.argv[1]) if sys.argv[1:] else 8060
web = sys.argv[2] if sys.argv[2:] else Path(__file__).resolve().parent.parent / "build" / "web"


class Handler(SimpleHTTPRequestHandler):
    extensions_map = {**SimpleHTTPRequestHandler.extensions_map, ".wasm": "application/wasm"}

    def end_headers(self):
        self.send_header("Cache-Control", "no-cache")
        super().end_headers()


print(f"Border Command: http://localhost:{port}/   (Ctrl+C stops it)")
ThreadingHTTPServer(("127.0.0.1", port), partial(Handler, directory=web)).serve_forever()
