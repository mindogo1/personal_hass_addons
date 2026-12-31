"""Use TitleCardMaker like its web page does. The first argument is the start of its addresses, which 2.16 changed."""
import json, sys, urllib.error, urllib.request

BASE = "http://127.0.0.1:4242" + sys.argv[1]
NEW = sys.argv[1] == "/api/v2"
KEY = "0123456789abcdef0123456789abcdef"
DOWNLOADED = "Yozora/RetroTitleCard"  # a card type with a font and pictures of its own


def call(path, body=None, method=None, base=BASE):
    request = urllib.request.Request(base + path, None if body is None else json.dumps(body).encode(),
                                     {"Content-Type": "application/json"}, method=method)
    try:
        with urllib.request.urlopen(request, timeout=60) as answer:
            return answer.status, answer.read()
    except urllib.error.HTTPError as problem:
        return problem.code, problem.read()


def ok(answer):
    if answer[0] not in (200, 201):
        sys.exit(f"HTTP {answer[0]}: {answer[1][:400]!r}")
    return json.loads(answer[1] or b"null")


def items(path):
    answer = ok(call(path))
    return answer["items"] if isinstance(answer, dict) else answer


def fill():
    font = ok(call("/fonts/font/new" if NEW else "/fonts/new", {"name": "Kept font", "color": "#123456", "size": 1.25}))
    template = ok(call("/templates/template/new" if NEW else "/templates/new", {"name": "Kept template", "card_type": "tinted frame", "font_id": font["id"]}))
    ok(call("/templates/template/new" if NEW else "/templates/new", {"name": "Downloaded", "card_type": DOWNLOADED}))
    series = ok(call("/series/new", {"name": "Kept Series ąč", "year": 2020, "template_ids": [template["id"]]}))
    ok(call("/episodes/new", {"series_id": series["id"], "title": "Kept Episode", "season_number": 2, "episode_number": 3}))
    ok(call("/connection/sonarr/new", {"name": "Kept Sonarr", "url": "http://sonarr:8989/", "api_key": KEY}))
    check()


def check():
    font, = [f for f in items("/fonts/all") if f["name"] == "Kept font"]
    assert (font["color"], font["size"]) == ("#123456", 1.25), font
    template, = [t for t in items("/templates/all") if t["name"] == "Kept template"]
    assert (template["card_type"], template["font_id"]) == ("tinted frame", font["id"]), template
    downloaded, = [t for t in items("/templates/all") if t["name"] == "Downloaded"]
    assert downloaded["card_type"] == DOWNLOADED, downloaded
    series, = [s for s in items("/series/all") if s["name"] == "Kept Series ąč"]
    assert series["year"] == 2020, series
    episode, = items(f"/episodes/series/{series['id']}")
    assert (episode["title"], episode["season_number"], episode["episode_number"]) == ("Kept Episode", 2, 3), episode
    sonarr, = items("/connection/sonarr/all")
    assert (sonarr["name"], sonarr["enabled"]) == ("Kept Sonarr", True), sonarr  # its address and key are sent encrypted


def add(name):
    ok(call("/fonts/font/new", {"name": name}))
    assert [f for f in items("/fonts/all") if f["name"] == name]


def picture(card_type=None):
    """Make a card for the kept episode with ImageMagick, and download it."""
    series, = [s for s in items("/series/all") if s["name"] == "Kept Series ąč"]
    episode, = items(f"/episodes/series/{series['id']}")
    address = ok(call(f"/cards/preview/episode/{episode['id']}", {"update_episode": {}, "update_series": {"card_type": card_type} if card_type else {}}))
    status, body = call("/" + address.lstrip("/"), base="http://127.0.0.1:4242")
    assert status == 200 and len(body) > 1000 and (body[:3] == b"\xff\xd8\xff" or body[8:12] == b"WEBP"), (address, status, body[:20])


def logo():
    """Download an SVG logo, which TitleCardMaker turns into a PNG."""
    series, = [s for s in items("/series/all") if s["name"] == "Kept Series ąč"]
    request = urllib.request.Request(f"{BASE}/sources/series/{series['id']}/logo/upload", b"url=http://sonarr:8989/logo.svg",
                                     {"Content-Type": "application/x-www-form-urlencoded"}, method="PUT")
    urllib.request.urlopen(request, timeout=60).read()


def login():
    """Turn on the login as the documentation says, and check that it is needed afterwards."""
    ok(call("/auth/enable", method="POST"))
    assert call("/fonts/all")[0] == 401
    form = b"username=admin&password=password"
    request = urllib.request.Request(BASE + "/auth/authenticate", form, {"Content-Type": "application/x-www-form-urlencoded"})
    assert json.load(urllib.request.urlopen(request, timeout=60))["access_token"]


def address(path, expected):
    status = call(path, {}, "POST", "http://127.0.0.1:4242")[0]
    assert (status == 404) == (expected == "gone"), (path, status)


{f.__name__: f for f in (fill, check, add, picture, logo, login, address)}[sys.argv[2]](*sys.argv[3:])
