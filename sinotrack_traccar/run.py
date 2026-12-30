"""Home Assistant app entry point: copy positions from SinoTrack to Traccar, history included."""
import json
import os
import sys
import time
from datetime import datetime

from sinotrack import LoginRefused, SinoTrack, SinoTrackError, TraccarError, send_to_traccar

OPTIONS = "/data/options.json"
STATE = "/data/state.json"
LOGIN_RETRY = 300
DAY = 86400
LATE = 3600  # SinoTrack may add a point to its history this long after it was recorded


def fix_time(pos):
    return int(datetime.fromisoformat(pos["time"]).timestamp())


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
        dev = self.state.setdefault(device, {"filled": now - self.history_days * DAY, "live": []})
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
            if send_to_traccar(self.url, pos):
                print(f"Sent {device} position from {pos['time']}")
            else:
                print(f"Skipped {device}: no valid fix at {pos['time']}")
            dev["live"].append(now)
        self.save()
        return problem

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
                            count += send_to_traccar(self.url, p)
                        dev["filled"] = t
                # Nothing more to come for this stretch, except possibly its most recent part.
                dev["filled"] = max(dev["filled"], min(end, now - LATE))
            finally:
                dev["live"] = [t for t in dev["live"] if t > dev["filled"]]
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

    forwarder, last_problem = Forwarder(api, opt["traccar_url"], opt["history_days"]), None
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
