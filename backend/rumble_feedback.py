import json
import threading
import os
import sys

from websockets.exceptions import ConnectionClosed
from websockets.sync.server import serve


class RumbleFeedback:
    RUMBLE_PORT = 4648

    def __init__(self):
        self._connections = set()
        self._large_motor = 0
        self._small_motor = 0
        self._lock = threading.Lock()
        self._server = None
        self._server_thread = None
        self._log_path = self._log_path()

    @staticmethod
    def _log_path():
        if getattr(sys, "frozen", False):
            directory = os.path.dirname(sys.executable)
        else:
            directory = os.path.dirname(os.path.abspath(__file__))
        return os.path.join(directory, "rumble.log")

    def _log(self, message):
        with open(self._log_path, "a", encoding="utf-8") as log_file:
            log_file.write(message + "\n")
        print(message)

    def start(self):
        if self._server is not None:
            return
        self._server = serve(self._handler, "0.0.0.0", self.RUMBLE_PORT)
        self._log(f"Rumble WebSocket listening on port {self.RUMBLE_PORT}.")
        self._server_thread = threading.Thread(
            target=self._server.serve_forever,
            daemon=True,
        )
        self._server_thread.start()

    def stop(self):
        if self._server is None:
            return
        self._server.shutdown()
        self._server = None

    def _handler(self, connection):
        with self._lock:
            self._connections.add(connection)
            large_motor = self._large_motor
            small_motor = self._small_motor
        self._log(f"Rumble WebSocket client connected: {connection.remote_address[0]}.")
        try:
            connection.send(self._message(large_motor, small_motor))
            for _ in connection:
                pass
        except ConnectionClosed:
            pass
        finally:
            with self._lock:
                self._connections.discard(connection)
            self._log("Rumble WebSocket client disconnected.")

    def on_vibration(self, client, target, large_motor, small_motor, led_number, user_data):
        large_motor = max(0, min(255, int(large_motor)))
        small_motor = max(0, min(255, int(small_motor)))
        with self._lock:
            self._large_motor = large_motor
            self._small_motor = small_motor
            connections = tuple(self._connections)

        message = self._message(large_motor, small_motor)
        for connection in connections:
            try:
                connection.send(message)
            except (ConnectionClosed, OSError) as error:
                print(f"Unable to send controller rumble feedback: {error}")

    @staticmethod
    def _message(large_motor, small_motor):
        average_motor = (large_motor + small_motor) / 2.0
        intensity = round(average_motor / 255.0 * 100)
        return json.dumps(
            {
                "large_motor": large_motor / 255.0,
                "small_motor": small_motor / 255.0,
                "intensity": intensity,
            }
        )
