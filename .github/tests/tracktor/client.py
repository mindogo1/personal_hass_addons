"""Use Tracktor's API like its web page does: "fill" a new installation, or "check" that everything is still there."""
import json, sys, urllib.error, urllib.request

BASE = "http://127.0.0.1:3000/api/"
LOGIN = {"username": "tester", "password": "made-up-password"}
VEHICLE = {"id": None, "make": "Test", "model": "Wagon", "year": 2015, "licensePlate": "ABC123", "vin": None,
           "color": "#1565c0", "odometer": 123456, "fuelType": "diesel", "vehicleType": "car"}
FILE = b"made-up receipt \x00\x01\x02" * 1000


def call(path, body=None, token=None, headers=None):
    headers = dict(headers or {})
    if token:
        headers["Authorization"] = "Bearer " + token
    if isinstance(body, dict):
        body, headers["Content-Type"] = json.dumps(body).encode(), "application/json"
    try:
        with urllib.request.urlopen(urllib.request.Request(BASE + path, body, headers), timeout=15) as answer:
            return answer.status, answer.read()
    except urllib.error.HTTPError as problem:
        return problem.code, problem.read()


def data(answer):
    status, body = answer
    if status not in (200, 201):
        sys.exit(f"HTTP {status}: {body[:300]!r}")
    return json.loads(body)["data"]


def login():
    return data(call("auth", LOGIN))["sessionToken"]


def fill(note):
    data(call("auth/register", LOGIN))
    token = login()
    data(call("vehicles", VEHICLE, token))
    form = (b'--x\r\nContent-Disposition: form-data; name="file"; filename="receipt.pdf"\r\n'
            b"Content-Type: application/pdf\r\n\r\n" + FILE + b"\r\n--x--\r\n")
    saved = data(call("files", form, token, {"Content-Type": "multipart/form-data; boundary=x"}))
    open(note, "w").write(saved["filename"])


def check(note):
    token = login()
    vehicles = data(call("vehicles", token=token))
    assert [(v["make"], v["model"], v["licensePlate"], v["odometer"]) for v in vehicles] == \
        [("Test", "Wagon", "ABC123", 123456)], vehicles
    status, body = call("files/" + open(note).read(), token=token)
    assert (status, body) == (200, FILE), (status, len(body))


def locked():
    for path in ("vehicles", "%76ehicles", "files/x"):
        status, body = call(path)
        assert status in (401, 404), (path, status, body[:200])


def notifications(password="made-up-token"):
    token = login()
    if not data(call("notification-providers", token=token)):
        data(call("notification-providers", {
            "name": "Test", "type": "gotify", "channels": ["reminder"],
            "config": {"type": "gotify", "serverUrl": "https://gotify.example.com", "appToken": password}}, token))
    assert len(data(call("notification-providers", token=token))) == 1


{"fill": fill, "check": check, "locked": locked, "notifications": notifications}[sys.argv[1]](*sys.argv[2:])
