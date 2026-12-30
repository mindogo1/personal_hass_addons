"""Home Assistant app entry point: poll SinoTrack and forward new positions to Traccar."""
import json
import sys
import time

from sinotrack import LoginRefused, SinoTrack, SinoTrackError, send_to_traccar

OPTIONS = "/data/options.json"
LOGIN_RETRY = 300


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

    sent, last_problem = {}, None
    while True:
        problem = None
        try:
            positions = api.positions()
            if not positions:
                problem = "SinoTrack returned no trackers for this account"
        except SinoTrackError as e:
            positions, problem = [], str(e)
        for pos in positions:
            if sent.get(pos["device"]) == pos["time"]:
                continue
            try:
                if send_to_traccar(opt["traccar_url"], pos):
                    print(f"Sent {pos['device']} position from {pos['time']}")
                else:
                    print(f"Skipped {pos['device']}: no valid fix at {pos['time']}")
                sent[pos["device"]] = pos["time"]
            except SinoTrackError as e:
                problem = str(e)  # not marked as sent, so it is retried next round
        if problem != last_problem:  # log a lasting problem once, not every round
            print(problem or "Working again")
            last_problem = problem
        time.sleep(opt["interval"])


if __name__ == "__main__":
    main()
