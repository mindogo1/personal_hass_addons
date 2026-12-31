"""Things the AppArmor profile must refuse. Runs inside the app's container, as root."""
import os
import socket


def write(path):
    with open(path, "a"):
        pass


def read(path):
    with open(path, "rb") as f:
        f.read(1)


PROBES = {
    "change its own options": lambda: write("/data/options.json"),
    "create another file in /data": lambda: write("/data/other"),
    "change its own code": lambda: write("/app/run.py"),
    "write to /tmp": lambda: write("/tmp/x"),
    "read /etc/shadow": lambda: read("/etc/shadow"),
    "start a shell": lambda: os.posix_spawn("/bin/busybox", ["busybox", "true"], {}),
    "open a raw socket": lambda: socket.socket(socket.AF_INET, socket.SOCK_RAW, socket.IPPROTO_ICMP),
}
for name, probe in PROBES.items():
    try:
        probe()
        print(f"FAIL could {name}")
    except PermissionError:
        print(f"PASS can't {name}")
