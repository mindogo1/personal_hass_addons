"""Uses Wallos through its web pages, like a browser. All data is made up."""
import http.cookiejar
import re
import struct
import sys
import urllib.error
import urllib.parse
import urllib.request
import zlib

SITE = "http://127.0.0.1:8282/"
USER = {"username": "tester", "password": "made-up-password"}
NAME = "Kept Stream ąč"
cookies = http.cookiejar.CookieJar()
browser = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(cookies))


def call(path, data=None, headers={}):
    if isinstance(data, dict):
        data = urllib.parse.urlencode(data).encode()
    try:
        with browser.open(urllib.request.Request(SITE + path, data, headers), timeout=60) as answer:
            return answer.status, answer.geturl(), answer.read()
    except urllib.error.HTTPError as error:
        return error.code, path, error.read()


def picture():
    """A PNG, 200 by 200 pixels."""
    part = lambda kind, data: struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    return (b"\x89PNG\r\n\x1a\n" + part(b"IHDR", struct.pack(">IIBBBBB", 200, 200, 8, 2, 0, 0, 0))
            + part(b"IDAT", zlib.compress((b"\0" + b"\x20\x60\xa0" * 200) * 200)) + part(b"IEND", b""))


def post(path, fields={}, files={}):
    """Send a form with files, with the token the page carries."""
    token = re.search(rb'csrfToken = "([0-9a-f]+)"', call("subscriptions.php")[2])
    line, body = "made-up-boundary", b""
    for name, value in fields.items():
        body += f'--{line}\r\nContent-Disposition: form-data; name="{name}"\r\n\r\n{value}\r\n'.encode()
    for name, (filename, kind, data) in files.items():
        body += (f'--{line}\r\nContent-Disposition: form-data; name="{name}"; filename="{filename}"\r\n'
                 f'Content-Type: {kind}\r\n\r\n').encode() + data + b"\r\n"
    status, _, answer = call(path, body + f"--{line}--\r\n".encode(), {
        "Content-Type": f"multipart/form-data; boundary={line}", "X-CSRF-Token": token[1].decode() if token else ""})
    assert status == 200, (path, status, answer[:300])
    return answer


def register():
    status, address, page = call("registration.php", {
        **USER, "firstname": "Test", "lastname": "Person", "email": "tester@example.com",
        "confirm_password": USER["password"], "main_currency": "EUR", "language": "en"})
    assert status == 200 and "login.php" in address, (status, address, page[-500:])


def login():
    status, address, page = call("login.php", USER)
    assert status == 200 and "login.php" not in address, (status, address)


def add(name):
    answer = post("endpoints/subscription/add.php", {
        "name": name, "price": "12.34", "currency_id": 1, "frequency": 1, "cycle": 3, "next_payment": "2020-01-15",
        "auto_renew": "on", "start_date": "2020-01-15", "payment_method_id": 1, "payer_user_id": 1, "category_id": 2,
        "notes": "", "url": "", "logo-url": "", "notifications": "on", "notify_days_before": 1,
        "cancellation_date": "", "replacement_subscription_id": ""},
        {"logo": ("logo.png", "image/png", picture())})
    assert b"Success" in answer, answer[:300]


def page():
    return call("subscriptions.php")[2].decode() + call("endpoints/subscriptions/get.php")[2].decode()


def logo():
    return re.search(r"images/uploads/logos/([^\"'\s?]+\.(?:png|webp))", page())[1]


def fill():
    register()
    login()
    add(NAME)


def check():
    login()
    text = page()
    assert NAME in text, "subscription missing"
    assert re.search(r"12[.,]34", text), "price missing"
    status, _, image = call("images/uploads/logos/" + logo())
    assert status == 200 and image[:4] in (b"\x89PNG", b"RIFF"), (status, image[:40])


def closed():
    """The data folder can't be opened by its own address, and nobody else can sign up."""
    login()
    for path in ("db/wallos.db", "db/wallos.db.bak.1", "db/logos/" + logo(), "db/"):
        assert call(path)[0] == 403, (path, call(path)[0])
    cookies.clear()  # log out
    assert "login.php" in call("registration.php")[1], "sign-up is open"
    assert "login.php" in call("subscriptions.php")[1], "subscriptions open without a login"


def restore():
    """Download a backup, add something, put the backup back."""
    login()
    backup = post("endpoints/db/backup.php")
    assert backup[:2] == b"PK", backup[:300]
    add("Added later")
    assert "Added later" in page()
    answer = post("endpoints/db/restore.php", files={"file": ("backup.zip", "application/zip", backup)})
    assert b'"success":true' in answer, answer[:300]
    login()
    assert "Added later" not in page(), "still there after restoring"
    check()


globals()[sys.argv[1]]()
