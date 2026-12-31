"""Home Assistant app entry point: copy positions from SinoTrack to Traccar, history included."""
import json
import math
import os
import signal
import sys
import time
import urllib.parse
from datetime import datetime

from sinotrack import LoginRefused, SinoTrack, SinoTrackError, TraccarError, send_to_traccar

OPTIONS = "/data/options.json"
STATE = "/data/history-2.json"  # renamed in 1.2.1 so that history is imported again
TRACCAR_APP = "a0d7b954-traccar"  # name of the Traccar app on Home Assistant's app network
LOGIN_RETRY = 300
DAY = 86400
LATE = 3600  # SinoTrack may add a point to its history this long after it was recorded
PAUSE = 0.02  # between history points: Traccar logs each one, and faster floods the system log


def fix_time(pos):
    return int(datetime.fromisoformat(pos["time"]).timestamp())


def traccar_address(url):
    """Before 1.3.0 this app shared the host's network, so saved options may still say 127.0.0.1."""
    parts = urllib.parse.urlsplit(url)
    if parts.hostname not in ("127.0.0.1", "localhost"):
        return url
    url = parts._replace(netloc=f"{TRACCAR_APP}:{parts.port or 5055}").geturl()
    print(f"Using {url}: this app no longer shares Home Assistant's network, so 127.0.0.1 won't work")
    return url


def metres(lat1, lon1, lat2, lon2):
    lat1, lon1, lat2, lon2 = map(math.radians, (lat1, lon1, lat2, lon2))
    h = (math.sin((lat2 - lat1) / 2) ** 2
         + math.cos(lat1) * math.cos(lat2) * math.sin((lon2 - lon1) / 2) ** 2)
    return 2 * 6371000 * math.asin(math.sqrt(h))


class Forwarder:
    """Remembers per device how far history was copied, so restarts neither repeat nor lose points."""

    def __init__(self, api, url, history_days):
        self.api, self.url, self.history_days = api, url, history_days
        try:
            with open(STATE, encoding="utf-8") as f:
                self.state = json.load(f)
        except (OSError, ValueError):
            self.state = {}

    def save(self):
        with open(STATE + ".tmp", "w", encoding="utf-8") as f:
            json.dump(self.state, f)
        os.replace(STATE + ".tmp", STATE)

    def update(self, pos):
        """Send everything new for one device. Returns a problem to report, or None."""
        device, now = pos["device"], fix_time(pos)
        # filled: history is copied up to here. live: later fixes that were already sent.
        # track: [time, lat, lon, odometer] of the last point up to filled and of all later ones.
        dev = self.state.setdefault(
            device, {"filled": now - self.history_days * DAY, "live": [], "track": []})
        if now <= dev["filled"] or now in dev["live"]:
            return None
        problem = None
        try:
            self.fill(device, dev, now)
        except TraccarError:
            raise
        except SinoTrackError as e:
            problem = f"Can't read history, will try again: {e}"  # still send the live position
        if now > dev["filled"] and now not in dev["live"]:
            if self.send(dev, pos):
                print(f"Sent {device} position from {pos['time']}")
            else:
                print(f"Skipped {device}: no valid fix at {pos['time']}")
            dev["live"].append(now)
        self.save()
        return problem

    def send(self, dev, pos):
        """Send one point with an odometer added up from the GPS points: SinoTrack's own jumps about."""
        if not pos["valid"]:
            return False
        t, here, track = fix_time(pos), (pos["lat"], pos["lon"]), dev["track"]
        if any(p[0] == t for p in track):
            return False  # SinoTrack sometimes returns two points for the same second
        before = [p for p in track if p[0] < t]
        after = [p for p in track if p[0] > t]
        # Starts at 1 because Traccar takes 0 to mean there is no odometer.
        odometer = before[-1][3] + metres(*before[-1][1:3], *here) if before else 1
        if after:  # a late point must not end up above the ones that follow it
            odometer = min(odometer, after[0][3])
        if not send_to_traccar(self.url, pos, round(odometer)):
            return False
        dev["track"] = before + [[t, *here, odometer]] + after
        return True

    @staticmethod
    def prune(dev):
        dev["live"] = [t for t in dev["live"] if t > dev["filled"]]
        old = [p for p in dev["track"] if p[0] <= dev["filled"]]
        dev["track"] = old[-1:] + dev["track"][len(old):]

    def fill(self, device, dev, now):
        first, total = "imported" not in dev, 0
        if first:
            print(f"Importing {device} history since {datetime.fromtimestamp(dev['filled']):%Y-%m-%d %H:%M}")
        while dev["filled"] < now:
            start, end = dev["filled"] + 1, min(dev["filled"] + DAY, now)
            points = sorted((p for p in self.api.history(device, start, end) if p["time"]), key=fix_time)
            count = 0
            try:
                for p in points:
                    t = fix_time(p)
                    if start <= t <= end:
                        if t not in dev["live"]:
                            count += self.send(dev, p)
                            time.sleep(PAUSE)
                        dev["filled"] = t
                        self.prune(dev)
                # Nothing more to come for this stretch, except possibly its most recent part.
                dev["filled"] = max(dev["filled"], min(end, now - LATE))
            finally:
                self.prune(dev)
                self.save()
            total += count
            if count:
                print(f"Sent {count} {device} positions from history, "
                      f"{datetime.fromtimestamp(start):%Y-%m-%d %H:%M} to {datetime.fromtimestamp(end):%Y-%m-%d %H:%M}")
            if end == now:
                break
        if first:
            dev["imported"] = total
            print(f"History import finished, {total} positions" if total
                  else "SinoTrack returned no history for this tracker")


def main():
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))  # stop cleanly, with progress saved
    with open(OPTIONS, encoding="utf-8") as f:
        opt = json.load(f)
    server = None if opt["server"] == "auto" else opt["server"]
    api = SinoTrack(str(opt["username"]), str(opt["password"]), server)

    while True:
        try:
            api.login()
            break
        except LoginRefused as e:
            sys.exit(f"{e} Check the username and password on the Configuration tab, then start again.")
        except SinoTrackError as e:
            print(f"Can't log in yet, retrying in {LOGIN_RETRY // 60} minutes: {e}")
            time.sleep(LOGIN_RETRY)
    print(f"Logged in to SinoTrack on {api.server}, checking every {opt['interval']} s")

    forwarder, last_problem = Forwarder(api, traccar_address(opt["traccar_url"]), opt["history_days"]), None
    while True:
        problem = None
        try:
            positions = api.positions()
            if not positions:
                problem = "SinoTrack returned no trackers for this account"
        except SinoTrackError as e:
            positions, problem = [], str(e)
        for pos in positions:
            if not pos["time"]:
                continue
            try:
                problem = forwarder.update(pos) or problem
            except SinoTrackError as e:
                problem = str(e)  # what wasn't sent is retried next round
        if problem != last_problem:  # log a lasting problem once, not every round
            print(problem or "Working again")
            last_problem = problem
        time.sleep(opt["interval"])


if __name__ == "__main__":
    main()
