"""Use ByteStash like its web page does."""
import json, sys, urllib.error, urllib.request

BASE = "http://127.0.0.1:5000/api/"
CODE = "echo 'made-up snippet: ąčę ✓'\n" * 50


def call(path, body=None, token=None):
    headers = {"Content-Type": "application/json"}
    if token:
        headers["bytestashauth"] = "Bearer " + token
    try:
        with urllib.request.urlopen(urllib.request.Request(BASE + path, body and json.dumps(body).encode(), headers), timeout=15) as answer:
            return answer.status, answer.read()
    except urllib.error.HTTPError as problem:
        return problem.code, problem.read()


def ok(answer):
    if answer[0] not in (200, 201):
        sys.exit(f"HTTP {answer[0]}: {answer[1][:300]!r}")
    return json.loads(answer[1])


def person(name="tester"):
    return {"username": name, "password": "made-up-password"}


def snippets(token):
    answer = ok(call("snippets", token=token))
    return answer if isinstance(answer, list) else answer["data"]


def fill():
    token = ok(call("auth/register", person()))["token"]
    ok(call("snippets", {"title": "Kept", "description": "", "is_public": 0, "categories": ["test"],
                         "fragments": [{"file_name": "a.sh", "code": CODE, "language": "bash", "position": 0}]}, token))
    check()


def check():
    token = ok(call("auth/login", person()))["token"]
    found = [s for s in snippets(token) if s["title"] == "Kept"]
    assert len(found) == 1, found
    full = ok(call(f"snippets/{found[0]['id']}", token=token))
    assert full["fragments"][0]["code"] == CODE, full


def add(title):
    token = ok(call("auth/login", person()))["token"]
    ok(call("snippets", {"title": title, "description": "", "is_public": 0, "categories": [],
                         "fragments": [{"file_name": "b", "code": "x", "language": "bash", "position": 0}]}, token))


def locked():
    for path in ("snippets", "snippets/1", "keys", "admin/users"):
        assert call(path)[0] in (401, 403), path
    assert b"Kept" not in call("public/snippets")[1]


def signup(expected):
    status = call("auth/register", person("second"))[0]
    assert status == int(expected), status


{f.__name__: f for f in (fill, check, add, locked, signup)}[sys.argv[1]](*sys.argv[2:])
