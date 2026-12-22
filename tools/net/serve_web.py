"""Serves a web export on this PC with its own `_headers`, as Cloudflare does: without them the game's threads are refused.
    python tools/net/serve_web.py [port, 8775] [folder, build/web]"""
import functools
import http.server
import pathlib
import sys

port = int(sys.argv[1]) if len(sys.argv) > 1 else 8775
folder = pathlib.Path(sys.argv[2] if len(sys.argv) > 2 else "build/web")
EVERY = [line.strip().split(": ", 1) for line in (folder / "_headers").read_text().split("/*\n", 1)[1].split("\n/", 1)[0].splitlines()]


class Handler(http.server.SimpleHTTPRequestHandler):
    def end_headers(self):
        for name, value in EVERY:
            self.send_header(name, value)
        super().end_headers()

    def log_message(self, *_):
        pass


http.server.ThreadingHTTPServer(("127.0.0.1", port), functools.partial(Handler, directory=str(folder))).serve_forever()
