"""Stand-ins for SinoTrack (HTTPS) and Traccar (HTTP), with made-up positions."""
import base64
import json
import re
import ssl
import sys
import threading
import time
import urllib.parse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

FIELDS = ["strTEID", "nTime", "dbLat", "dbLon", "nSpeed", "nDirection", "nTEState", "nCarState", "nMileage"]
DEVICE, START, STEP = "1000000001", int(time.time()) - 3 * 86400, 300
received = []


def row(t):
    n = (t - START) / STEP
    # The odometer is nonsense on purpose, as SinoTrack's can be.
    return [DEVICE, str(t), f"{10 + n * 0.001:.6f}", "20.0", "36", "0", "0", "128", str(int(t * 7919 % 40_000_000))]


def track(start, end):
    times = [t for t in range(START, int(time.time()), STEP) if start <= t <= end]
    return [row(t) for t in times for _ in range(2 if (t - START) // STEP % 100 == 50 else 1)]


def answer(cmd, args, page):
    if cmd == "Proc_GetLoginType":
        return {"m_arrField": ["nType", "nLastLoginTime"], "m_arrRecord": [["2", "1"]]}
    if cmd == "Proc_LoginIMEI":
        return {"m_isResultOk": 1}
    if cmd == "Proc_GetLastPosition":
        return {"m_arrField": FIELDS, "m_arrRecord": [row(int(time.time()) // 5 * 5)]}
    if cmd == "Proc_GetTrack":
        rows = track(int(args[1]), int(args[2]))
        return {"m_arrField": FIELDS, "m_arrRecord": rows[(page - 1) * 500:page * 500],
                "m_nPageCount": -(-len(rows) // 500)}
    return {"m_isResultOk": 0}


class Quiet(BaseHTTPRequestHandler):
    def reply(self, body=b""):
        self.send_response(200)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


class SinoTrack(Quiet):
    def do_POST(self):
        form = urllib.parse.parse_qs(self.rfile.read(int(self.headers["Content-Length"])).decode())
        cmd, data, _, *paging = base64.b64decode(form["strToken"][0]).decode().split("\x1b")[0].split("\x11")
        page = int(paging[1]) if len(paging) > 2 else 1
        self.reply(json.dumps(answer(cmd, re.findall(r"N'([^']*)'", data), page)).encode())


class Traccar(Quiet):
    def do_GET(self):
        url = urllib.parse.urlparse(self.path)
        if url.path == "/received":
            return self.reply(json.dumps(received).encode())
        received.append(dict(urllib.parse.parse_qsl(url.query)))
        self.reply()


def serve(handler, port, cert=None):
    server = ThreadingHTTPServer(("", port), handler)
    if cert:
        context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
        context.load_cert_chain(cert)
        server.socket = context.wrap_socket(server.socket, server_side=True)
    threading.Thread(target=server.serve_forever, daemon=True).start()


if __name__ == "__main__":
    serve(SinoTrack, 443, sys.argv[1])
    serve(Traccar, 5055)
    threading.Event().wait()
