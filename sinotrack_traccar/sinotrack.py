#!/usr/bin/env python3
"""Read your own SinoTrack tracker from the SinoTrack web platform, and optionally feed it to Traccar.

Talks to the same JSON endpoint that www.sinotrack.com uses. Standard library only.

  python sinotrack.py                      current position(s) as JSON
  python sinotrack.py --watch 60           repeat every 60 s, one JSON line per new fix
  python sinotrack.py --history 24         last 24 hours of track points
  python sinotrack.py --history 24 --csv track.csv
  python sinotrack.py --watch 30 --traccar http://homeassistant.local:5055
                                           also send each new fix to Traccar (OsmAnd port)

--traccar works with --history too, to copy past track points. The device must already
exist in Traccar, with the SinoTrack device ID as its identifier.

Login: SINOTRACK_USER / SINOTRACK_PASSWORD environment variables, otherwise it asks.
User is what you type on the website: account name or the tracker's device ID.
"""
import argparse
import base64
import csv
import getpass
import hashlib
import json
import os
import random
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from datetime import datetime

# From the site's Config.js. "Auto select" on the website tries them in this order.
SERVERS = {n: f"https://{n}.sinotrack.com" for n in ("246", "242", "245", "217", "101", "218")}
ENDPOINT = "/APP/AppJson.asp"
ROW, TABLE = "\x11", "\x1b"
LOGIN_COMMANDS = {0: "Proc_Login", 1: "Proc_LoginAnother", 2: "Proc_LoginIMEI"}
PAGE_SIZE = 500


class SinoTrackError(Exception):
    pass


class LoginRefused(SinoTrackError):
    """SinoTrack answered, and the user or password is wrong."""


class TraccarError(SinoTrackError):
    """Traccar is unreachable or didn't accept a position."""


def _b64(text):
    return base64.b64encode(text.encode("utf-8")).decode("ascii")


def build_request(server, user, cmd, args, page=None, timestamp=None, rand=None):
    """Build the signed form fields the way the website does."""
    host = server.lower().split("://", 1)[-1]
    for _ in range(2):
        if len(host) % 3:
            host += "/"
    timestamp = str(timestamp if timestamp is not None else int(time.time() * 1000))
    rand = rand or str(random.randrange(10**13, 10**14))

    data = ",".join("N'" + str(a).replace("'", "''") + "'" for a in args)
    token = cmd + ROW + data + ROW + ROW
    if page:
        token += f"{PAGE_SIZE}{ROW}{page}{ROW}"
    token += TABLE
    for _ in range(2):
        if len(token) % 3:
            token += rand[2]

    app_id, token = _b64(host), _b64(token)
    sign = hashlib.md5((timestamp + rand + user + app_id + token).encode("utf-8")).hexdigest()
    return {"strAppID": app_id, "strUser": user, "nTimeStamp": timestamp,
            "strRandom": rand, "strSign": sign, "strToken": token}


def records(reply):
    return [dict(zip(reply.get("m_arrField") or [], row)) for row in reply.get("m_arrRecord") or []]


def _int(value, default=0):
    try:
        return int(float(value))
    except (TypeError, ValueError):
        return default


def _float(value):
    try:
        return float(value)
    except (TypeError, ValueError):
        return None


def tidy(rec):
    """Turn a raw position record into readable values (bit meanings from the site's code)."""
    te, car, fixed = _int(rec.get("nTEState")), _int(rec.get("nCarState")), _int(rec.get("nTime"))
    lat, lon = _float(rec.get("dbLat")), _float(rec.get("dbLon"))
    source = "wifi" if te & 4096 else "cell tower" if te & 8192 else "gps"
    located = lat is not None and lon is not None and (lat or lon)
    battery = (te & 0xFF0000) >> 16
    mileage = _float(rec.get("nMileage"))
    return {
        "device": rec.get("strTEID"),
        "time": datetime.fromtimestamp(fixed).astimezone().isoformat() if fixed > 0 else None,
        "online": time.time() - fixed < 600,
        "lat": lat,
        "lon": lon,
        "valid": bool(located and (te & 4096 or not te & 128)),
        "source": source,
        "speed_kmh": _float(rec.get("nSpeed")),
        "course": _float(rec.get("nDirection")),
        "engine_on": bool(car & 128),
        "battery_percent": min(battery, 100) if battery else None,
        "mileage_km": round(mileage / 1000, 2) if mileage is not None and mileage >= 0 else None,
        "gsm_signal": rec.get("nGSMSignal"),
        "gps_signal": rec.get("nGPSSignal"),
        "alarm_bits": _int(rec.get("nAlarmState")),
    }


def send_to_traccar(url, pos, odometer=None):
    """Send one position (odometer in metres) using Traccar's OsmAnd protocol.

    Returns False if there is nothing to send.
    """
    if not pos["valid"] or not pos["time"]:
        return False
    params = {
        "id": pos["device"],
        "timestamp": int(datetime.fromisoformat(pos["time"]).timestamp()),
        "lat": pos["lat"],
        "lon": pos["lon"],
        "speed": round((pos["speed_kmh"] or 0) / 1.852, 3),  # Traccar expects knots here
        "bearing": pos["course"] or 0,
        "ignition": "true" if pos["engine_on"] else "false",
    }
    if pos["battery_percent"] is not None:
        params["batt"] = pos["battery_percent"]
    if odometer is not None:
        params["odometer"] = odometer
    try:
        with urllib.request.urlopen(url.rstrip("/") + "/?" + urllib.parse.urlencode(params), timeout=20):
            return True
    except urllib.error.HTTPError as e:
        if e.code == 400:
            raise TraccarError(f"Traccar doesn't know device {pos['device']}. Add it in Traccar "
                                 "with exactly that identifier.") from e
        raise TraccarError(f"Traccar: {e}") from e
    except (urllib.error.URLError, OSError) as e:
        raise TraccarError(f"Traccar at {url}: {e}") from e


class SinoTrack:
    def __init__(self, user, password, server=None):
        self.user, self.password = user[:23], password[:23]  # the site truncates both to 23
        self.server = SERVERS.get(server, server)
        self.session_user, self.login_type = "", None

    def call(self, cmd, args, server=None, page=None):
        server = server or self.server
        body = urllib.parse.urlencode(
            build_request(server, self.session_user, cmd, args, page)).encode("ascii")
        req = urllib.request.Request(server + ENDPOINT, body, {"User-Agent": "Mozilla/5.0"})
        try:
            with urllib.request.urlopen(req, timeout=20) as resp:
                text = resp.read().decode("utf-8-sig", "replace")
        except (urllib.error.URLError, OSError) as e:
            raise SinoTrackError(f"{server}: {e}") from e
        try:
            reply = json.loads(text, strict=False)
        except ValueError:
            raise SinoTrackError(f"{server}: {cmd} returned something that isn't JSON: {text[:200]!r}")
        if not isinstance(reply, dict):
            raise SinoTrackError(f"{server}: unexpected reply to {cmd}: {text[:200]!r}")
        return reply

    def login(self):
        found, errors = [], []
        for server in [self.server] if self.server else SERVERS.values():
            try:
                rows = records(self.call("Proc_GetLoginType", [self.user, self.password], server))
            except SinoTrackError as e:
                errors.append(str(e))
                continue
            if rows and _int(rows[0].get("nType"), -1) in LOGIN_COMMANDS:
                found.append((_int(rows[0].get("nLastLoginTime")), server, _int(rows[0]["nType"])))
        if not found:
            # If a server was unreachable, the account may live there, so don't call it refused.
            raise (SinoTrackError if errors else LoginRefused)(
                "No server accepted this user and password." + "".join(f"\n  {e}" for e in errors))
        _, self.server, self.login_type = max(found, key=lambda f: f[0])

        reply = self.call(LOGIN_COMMANDS[self.login_type], [self.user, self.password])
        if not reply.get("m_isResultOk"):
            raise LoginRefused("Login was refused.")
        self.session_user = self.user
        if self.login_type == 1 and reply.get("m_arrRecord"):  # nickname -> real account name
            self.session_user = str(reply["m_arrRecord"][0][0])

    def positions(self):
        """Latest position of every tracker on the account you logged in with."""
        cmd = "Proc_GetLastPosition" if self.login_type == 2 else "Proc_GetUserPos"
        return [tidy(r) for r in records(self.call(cmd, [self.session_user]))]

    def history(self, device, start, end):
        points, page = [], 1
        while True:
            reply = self.call("Proc_GetTrack", [device, int(start), int(end), 1000000], page=page)
            rows = records(reply)
            points += [{**tidy(r), "device": device} for r in rows]
            if not rows or page >= _int(reply.get("m_nPageCount"), 1):
                return points
            page += 1


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--server", help="skip the server search: " + ", ".join(SERVERS))
    ap.add_argument("--watch", type=int, metavar="SECONDS", help="keep polling (minimum 30)")
    ap.add_argument("--history", type=float, metavar="HOURS", help="track points for the last HOURS")
    ap.add_argument("--csv", metavar="FILE", help="write results to a CSV file")
    ap.add_argument("--traccar", metavar="URL", help="send positions to Traccar, e.g. http://homeassistant.local:5055")
    args = ap.parse_args()
    if args.watch and (args.history or args.csv):
        ap.error("--watch can't be combined with --history or --csv")

    user = os.environ.get("SINOTRACK_USER") or input("SinoTrack user or device ID: ").strip()
    password = os.environ.get("SINOTRACK_PASSWORD") or getpass.getpass("SinoTrack password: ")
    api = SinoTrack(user, password, args.server)
    api.login()
    print(f"Logged in on {api.server}", file=sys.stderr)

    if args.watch:
        seen = {}
        while True:
            try:
                for pos in api.positions():
                    if seen.get(pos["device"]) != pos["time"]:
                        if args.traccar:
                            send_to_traccar(args.traccar, pos)  # on failure, retried next round
                        seen[pos["device"]] = pos["time"]
                        print(json.dumps(pos, ensure_ascii=False), flush=True)
            except SinoTrackError as e:
                print(e, file=sys.stderr)
            time.sleep(max(args.watch, 30))

    result = api.positions()
    if args.history:
        now = time.time()
        result = [p for d in result for p in api.history(d["device"], now - args.history * 3600, now)]
    if args.traccar:
        sent = sum(send_to_traccar(args.traccar, p) for p in result)
        print(f"Sent {sent} of {len(result)} positions to Traccar", file=sys.stderr)
    if args.csv:
        if not result:
            sys.exit("Nothing to write: SinoTrack returned no positions.")
        with open(args.csv, "w", newline="", encoding="utf-8") as f:
            writer = csv.DictWriter(f, result[0].keys())
            writer.writeheader()
            writer.writerows(result)
        print(f"Wrote {len(result)} rows to {args.csv}", file=sys.stderr)
    else:
        print(json.dumps(result, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    try:
        main()
    except SinoTrackError as e:
        sys.exit(f"SinoTrack: {e}")
    except KeyboardInterrupt:
        pass
