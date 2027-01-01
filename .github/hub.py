import http.server
import os
import sys

root, version = sys.argv[1], sys.argv[2]


class Hub(http.server.BaseHTTPRequestHandler):
    def do_HEAD(self):
        self.send_response(302)
        self.send_header("location", "http://127.0.0.1:8123/releases/tag/v" + version)
        self.end_headers()

    def do_GET(self):
        path = os.path.join(root, os.path.basename(self.path))
        if not self.path.startswith("/releases/download/v" + version + "/") or not os.path.isfile(path):
            self.send_error(404)
            return
        with open(path, "rb") as file:
            data = file.read()
        self.send_response(200)
        self.send_header("content-length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)


http.server.ThreadingHTTPServer(("127.0.0.1", 8123), Hub).serve_forever()
