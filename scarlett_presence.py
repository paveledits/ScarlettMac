import json
import os
from pathlib import Path
import socket
import stat
import struct
import threading
import time


SCARLETTMAC_ID = "1582528391834247220"
RETRY_SECONDS = 15


def _sockets():
    roots = [os.getenv(name) for name in ("XDG_RUNTIME_DIR", "TMPDIR", "TMP", "TEMP")]
    for root in dict.fromkeys(roots + ["/tmp"]):
        if root and os.path.isabs(root):
            for i in range(10):
                path = Path(root) / f"discord-ipc-{i}"
                try:
                    info = path.lstat()
                except OSError:
                    continue
                if stat.S_ISSOCK(info.st_mode) and info.st_uid == os.getuid():
                    yield str(path)


def _send(sock, opcode, data):
    if not isinstance(data, bytes):
        data = json.dumps(data).encode()
    sock.sendall(struct.pack("<II", opcode, len(data)) + data)


def _activity(sock, activity):
    _send(sock, 1, {"cmd": "SET_ACTIVITY", "nonce": str(time.monotonic_ns()),
                    "args": {"pid": os.getpid(), "activity": activity}})


class Presence(threading.Thread):
    def __init__(self, client_id, game_title):
        super().__init__(daemon=True)
        self.client_id = client_id
        self.game_title = game_title
        self.done = threading.Event()

    def close(self):
        self.done.set()
        if self.is_alive():
            self.join(timeout=1)

    def run(self):
        activity = {"type": 0, "details": self.game_title, "status_display_type": 2,
                    "state": "PLaying GTA 6 on mac using scarlettmac", "timestamps": {"start": int(time.time())}}
        if self.client_id == SCARLETTMAC_ID:
            activity["assets"] = {"large_image": "game-icon", "large_text": self.game_title}
        while not self.done.is_set():
            for path in _sockets():
                if self.done.is_set():
                    return
                try:
                    with socket.socket(socket.AF_UNIX) as sock:
                        sock.settimeout(0.25)
                        sock.connect(path)
                        self._session(sock, activity)
                except (OSError, ValueError, RecursionError):
                    continue
            self.done.wait(RETRY_SECONDS)

    def _session(self, sock, activity):
        _send(sock, 0, {"v": 1, "client_id": self.client_id})
        deadline = time.monotonic() + 5
        active = False
        buf = bytearray()
        while not self.done.is_set():
            if not active and time.monotonic() >= deadline:
                return
            try:
                chunk = sock.recv(8192)
            except socket.timeout:
                continue
            if not chunk:
                return
            buf.extend(chunk)
            while len(buf) >= 8:
                op, size = struct.unpack_from("<II", buf)
                if size > 65536 or op not in (1, 3, 4):
                    return
                if len(buf) < 8 + size:
                    break
                data = bytes(buf[8:8 + size])
                del buf[:8 + size]
                if op == 3:
                    _send(sock, 4, data)
                elif op == 1:
                    msg = json.loads(data)
                    if not isinstance(msg, dict) or msg.get("evt") == "ERROR":
                        return
                    if not active and msg.get("evt") == "READY" and not self.done.is_set():
                        _activity(sock, activity)
                        active = True
        if active:
            _activity(sock, None)
            sock.shutdown(socket.SHUT_WR)
            sock.recv(8192)
