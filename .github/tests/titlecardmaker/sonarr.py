"""A pretend Sonarr: answers only with the right key, and notes each correct request."""
import http.server, json, sys, urllib.parse


class Sonarr(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/logo.svg":
            self.send_response(200)
            self.end_headers()
            self.wfile.write(b'<svg xmlns="http://www.w3.org/2000/svg" width="40" height="20"><rect width="40" height="20" fill="red"/></svg>')
            return
        url = urllib.parse.urlparse(self.path)
        key = urllib.parse.parse_qs(url.query).get("apikey", [self.headers.get("X-Api-Key")])[0]
        good = key == "0123456789abcdef0123456789abcdef"
        if good:
            print("GOOD", url.path, flush=True)
        body = json.dumps({"appName": "Sonarr", "version": "4.0.0.0"} if url.path.endswith("status") else []).encode()
        self.send_response(200 if good else 401)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *_):
        pass


http.server.ThreadingHTTPServer(("0.0.0.0", 8989), Sonarr).serve_forever()
