import json
import os
from pathlib import Path
import socket
import struct
from tempfile import TemporaryDirectory
from threading import Event, Thread
import time
import unittest
from unittest.mock import patch

import scarlett_presence as rpc


def packet(op, payload):
    return struct.pack("<II", op, len(payload)) + payload


def read_frame(stream):
    opcode, length = struct.unpack("<II", stream.read(8))
    return opcode, stream.read(length)


class PresenceTests(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.path = str(Path(temp.name) / "discord-ipc-7")
        sockets = patch.object(rpc, "_sockets", return_value=[self.path])
        self.sockets = sockets.start()
        self.addCleanup(sockets.stop)
        retry = patch.object(rpc, "RETRY_SECONDS", 0.05)
        retry.start()
        self.addCleanup(retry.stop)
        self.presence = rpc.Presence(rpc.SCARLETTMAC_ID, "Grand Theft Auto VI")
        self.addCleanup(self.presence.close)

    def listen(self):
        self.server = socket.socket(socket.AF_UNIX)
        self.addCleanup(self.server.close)
        self.server.settimeout(2)
        self.server.bind(self.path)
        self.server.listen()

    def accept(self):
        peer, _ = self.server.accept()
        self.addCleanup(peer.close)
        peer.settimeout(2)
        stream = peer.makefile("rb")
        self.addCleanup(stream.close)
        op, payload = read_frame(stream)
        self.assertEqual(op, 0)
        self.assertEqual(json.loads(payload), {"client_id": self.presence.client_id, "v": 1})
        return peer, stream

    def test_presence_ping_and_clear(self):
        self.listen()
        start = int(time.time())
        self.presence.start()
        peer, stream = self.accept()
        ready = packet(1, b'{"cmd":"DISPATCH","evt":"READY"}')
        peer.sendall(ready[:5])
        peer.sendall(ready[5:] + packet(3, b"ping"))
        op, payload = read_frame(stream)
        self.assertEqual(op, 1)
        msg = json.loads(payload)
        self.assertEqual(msg["cmd"], "SET_ACTIVITY")
        self.assertEqual(msg["args"]["pid"], os.getpid())
        activity = msg["args"]["activity"]
        self.assertEqual(activity["details"], "Grand Theft Auto VI")
        self.assertEqual(activity["state"], "PLaying GTA 6 on mac using scarlettmac")
        self.assertEqual(activity["assets"], {"large_image": "game-icon", "large_text": "Grand Theft Auto VI"})
        self.assertEqual(activity["status_display_type"], 2)
        self.assertTrue(start <= activity["timestamps"]["start"] <= time.time())
        self.assertEqual(read_frame(stream), (4, b"ping"))
        closer = Thread(target=self.presence.close)
        closer.start()
        op, payload = read_frame(stream)
        self.assertEqual(op, 1)
        clear = json.loads(payload)
        self.assertEqual(clear["cmd"], "SET_ACTIVITY")
        self.assertIsNone(clear["args"]["activity"])
        peer.sendall(packet(1, b'{"cmd":"SET_ACTIVITY"}'))
        closer.join(2)
        self.assertFalse(self.presence.is_alive())

    def test_custom_application_uses_its_own_icon(self):
        self.presence.client_id = "123456789012345678"
        self.listen()
        self.presence.start()
        peer, stream = self.accept()
        peer.sendall(packet(1, b'{"evt":"READY"}'))
        self.assertNotIn("assets", json.loads(read_frame(stream)[1])["args"]["activity"])

    def test_reconnect_on_invalid_frames_and_close(self):
        self.listen()
        self.presence.start()
        for invalid in (packet(1, b'{"evt":"ERROR"}'), packet(1, b"invalid"),
                        struct.pack("<II", 1, 65537), packet(2, b"{}")):
            peer, stream = self.accept()
            peer.sendall(invalid)
            self.assertEqual(stream.read(1), b"")
        peer, stream = self.accept()
        peer.sendall(packet(1, b'{"evt":"READY"}'))
        self.assertEqual(json.loads(read_frame(stream)[1])["cmd"], "SET_ACTIVITY")

    def test_discord_absent(self):
        attempted = Event()
        self.sockets.side_effect = lambda: attempted.set() or []
        self.presence.start()
        self.assertTrue(attempted.wait(1))
        self.presence.close()
        self.assertFalse(self.presence.is_alive())
