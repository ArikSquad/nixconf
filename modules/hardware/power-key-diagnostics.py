import os
from pathlib import Path
import selectors
import struct
import time


EVENT = struct.Struct("@llHHi")
POWER_KEYS = {116: "KEY_POWER", 142: "KEY_SLEEP", 143: "KEY_WAKEUP", 356: "KEY_POWER2", 408: "KEY_RESTART"}
selector = selectors.DefaultSelector()
devices = {}


def disconnect(path):
    fd, _ = devices.pop(path)
    selector.unregister(fd)
    os.close(fd)


def discover():
    for path, (fd, _) in list(devices.items()):
        try:
            if os.stat(path).st_ino == os.fstat(fd).st_ino:
                continue
        except FileNotFoundError:
            pass
        disconnect(path)

    for entry in Path("/sys/class/input").glob("event*"):
        path = "/dev/input/" + entry.name
        if path in devices:
            continue
        try:
            bits = int((entry / "device/capabilities/key").read_text().replace(" ", ""), 16)
            if not any(bits & (1 << code) for code in POWER_KEYS):
                continue
            name = (entry / "device/name").read_text().strip()
            hardware_path = str((entry / "device").resolve())
            fd = os.open(path, os.O_RDONLY | os.O_NONBLOCK)
        except FileNotFoundError:
            continue
        identity = f"device={name!r} node={path} sysfs={hardware_path}"
        devices[path] = (fd, identity)
        selector.register(fd, selectors.EVENT_READ, path)
        print(f"WATCH {identity}", flush=True)


def main():
    next_discovery = 0
    while True:
        if time.monotonic() >= next_discovery:
            discover()
            next_discovery = time.monotonic() + 1
        for key, _ in selector.select(timeout=1):
            path = key.data
            fd, identity = devices[path]
            try:
                data = os.read(fd, EVENT.size * 64)
            except BlockingIOError:
                continue
            except OSError as error:
                print(f"DISCONNECT {identity} error={error}", flush=True)
                disconnect(path)
                continue
            if not data:
                disconnect(path)
                continue
            for seconds, micros, event_type, code, value in EVENT.iter_unpack(data):
                if event_type == 1 and code in POWER_KEYS:
                    print(f"POWER_EVENT time={seconds}.{micros:06d} key={POWER_KEYS[code]} value={value} {identity}", flush=True)
                elif event_type == 0 and code == 3:
                    print(f"EVENTS_DROPPED {identity}", flush=True)


if __name__ == "__main__":
    main()
