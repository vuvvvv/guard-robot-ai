
import asyncio
import json
import logging
import signal
import websockets
from websockets.asyncio.server import ServerConnection

from servo_controller import ServoController, SCAN
from gait import GaitController
from sensors import SensorManager
from camera_stream import CameraStream

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
)
logger = logging.getLogger(__name__)

WS_HOST = "0.0.0.0"
WS_PORT = 8765
CAM_PORT = 8080

# Guard mode scan sweep angles
SCAN_ANGLES = [30, 60, 90, 120, 150]


class RobotServer:
    def __init__(self):
        self._servo  = ServoController()
        self._gait   = GaitController(self._servo)
        self._sensor = SensorManager()
        self._camera = CameraStream(port=CAM_PORT)
        self._mode   = "manual"
        self._clients: set[ServerConnection] = set()
        self._guard_task: asyncio.Task | None = None
        self._sensor_task: asyncio.Task | None = None
        self._scan_idx = 0

    # ------------------------------------------------------------------
    # Client handling
    # ------------------------------------------------------------------

    async def handle_client(self, ws: ServerConnection) -> None:
        self._clients.add(ws)
        addr = ws.remote_address
        logger.info("Client connected: %s", addr)
        try:
            await ws.send(json.dumps({"type": "status", "mode": self._mode}))
            async for raw in ws:
                try:
                    await self._process(ws, json.loads(raw))
                except json.JSONDecodeError:
                    logger.warning("Invalid JSON from %s", addr)
        except websockets.exceptions.ConnectionClosed:
            pass
        finally:
            self._clients.discard(ws)
            logger.info("Client disconnected: %s", addr)

    async def _process(self, ws: ServerConnection, cmd: dict) -> None:
        t = cmd.get("type", "")

        if t == "set_mode":
            await self._change_mode(cmd.get("mode", "manual"))

        elif t == "move":
            if self._mode == "manual":
                direction = cmd.get("direction", "stop")
                speed = int(cmd.get("speed", 60))
                await self._gait.move(direction, speed)

        elif t == "scan":
            angle = int(cmd.get("angle", 90))
            self._servo.set_angle(SCAN, angle)

        elif t == "ping":
            await ws.send(json.dumps({"type": "pong"}))

    # ------------------------------------------------------------------
    # Mode management
    # ------------------------------------------------------------------

    async def _change_mode(self, new_mode: str) -> None:
        logger.info("Mode change: %s → %s", self._mode, new_mode)
        self._mode = new_mode

        await self._gait.stop_async()
        self._servo.reset_all()

        # Cancel background tasks
        if self._guard_task:
            self._guard_task.cancel()
            self._guard_task = None

        if new_mode in ("scout", "guard"):
            self._sensor.enable()
        else:
            self._sensor.disable()

        if new_mode == "guard":
            self._guard_task = asyncio.create_task(self._guard_loop())

        await self._broadcast({"type": "status", "mode": self._mode})

    # ------------------------------------------------------------------
    # Guard loop
    # ------------------------------------------------------------------

    async def _guard_loop(self) -> None:
        logger.info("Guard loop started")
        last_alert_time = 0.0

        while self._mode == "guard":
            presence = self._sensor.get_presence()   # LD2420 OT1 — person within configured range (≤30 cm)
            motion   = self._sensor.get_motion()     # LD2420 OT2

            # LD2420 presence signal already means ≤30 cm; no HC-SR04 check needed
            if presence:
                now = asyncio.get_event_loop().time()
                if now - last_alert_time > 4.0:   # debounce 4 s
                    last_alert_time = now
                    scan = await self._do_scan()
                    direction = _angle_to_direction(scan["min_angle"])
                    await self._broadcast({
                        "type":      "alert",
                        "level":     "danger",
                        "message":   "تم اكتشاف شخص!",
                        "direction": direction,
                        "distance":  scan["min_distance"],
                    })
                    await asyncio.sleep(1.0)
            else:
                # Periodic sweep — rotate scan servo and send sensor data
                angle = SCAN_ANGLES[self._scan_idx % len(SCAN_ANGLES)]
                self._scan_idx += 1
                self._servo.set_angle(SCAN, angle)
                await asyncio.sleep(0.25)
                dist = self._sensor.get_distance()
                await self._broadcast({
                    "type":       "sensor_data",
                    "distance":   dist,
                    "scan_angle": angle,
                    "presence":   presence,
                    "motion":     motion,
                })
                await asyncio.sleep(0.25)

    async def _do_scan(self) -> dict:
        results = []
        for angle in SCAN_ANGLES:
            self._servo.set_angle(SCAN, angle)
            await asyncio.sleep(0.2)
            dist = self._sensor.get_distance()
            results.append({"angle": angle, "distance": dist})
        self._servo.set_angle(SCAN, 90)

        valid = [r for r in results if r["distance"] > 0]
        if valid:
            closest = min(valid, key=lambda x: x["distance"])
        else:
            closest = {"angle": 90, "distance": -1}

        return {
            "readings":     results,
            "min_distance": closest["distance"],
            "min_angle":    closest["angle"],
        }

    # ------------------------------------------------------------------
    # Sensor broadcast loop (scout mode)
    # ------------------------------------------------------------------

    async def _sensor_broadcast_loop(self) -> None:
        last_person_alert = 0.0

        while True:
            if self._mode == "scout":
                angle = SCAN_ANGLES[self._scan_idx % len(SCAN_ANGLES)]
                self._scan_idx += 1
                self._servo.set_angle(SCAN, angle)
                await asyncio.sleep(0.3)
                dist          = self._sensor.get_distance()
                presence      = self._sensor.get_presence()
                motion        = self._sensor.get_motion()
                ld2420_dist   = self._sensor.get_ld2420_distance()
                await self._broadcast({
                    "type":           "sensor_data",
                    "distance":       dist,
                    "scan_angle":     angle,
                    "presence":       presence,
                    "motion":         motion,
                    "ld2420_distance": ld2420_dist,
                })

                # Camera-based detection alert for persons and animals (debounced 5 s)
                detected = self._camera.get_detected_objects()
                if detected:
                    now = asyncio.get_event_loop().time()
                    if now - last_person_alert > 5.0:
                        last_person_alert = now
                        parts = [f"{cnt} {lbl}" for lbl, cnt in detected.items()]
                        await self._broadcast({
                            "type":    "alert",
                            "level":   "danger",
                            "message": f"الكاميرا: تم رصد {', '.join(parts)}!",
                        })

            await asyncio.sleep(0.4)

    # ------------------------------------------------------------------
    # Helpers
    # ------------------------------------------------------------------

    async def _broadcast(self, payload: dict) -> None:
        if not self._clients:
            return
        msg = json.dumps(payload)
        await asyncio.gather(
            *(c.send(msg) for c in list(self._clients)),
            return_exceptions=True,
        )

    # ------------------------------------------------------------------
    # Entry point
    # ------------------------------------------------------------------

    async def run(self) -> None:
        self._camera.start()
        asyncio.create_task(self._sensor_broadcast_loop())

        stop = asyncio.get_running_loop().create_future()

        def _sig(*_):
            stop.set_result(None)

        for sig in (signal.SIGINT, signal.SIGTERM):
            signal.signal(sig, _sig)

        async with websockets.serve(self.handle_client, WS_HOST, WS_PORT):
            logger.info("WebSocket server: ws://%s:%d", WS_HOST, WS_PORT)
            logger.info("Camera server:    http://%s:%d", WS_HOST, CAM_PORT)
            await stop

        self._servo.reset_all()
        self._sensor.cleanup()
        self._camera.stop()
        logger.info("Server stopped.")


def _angle_to_direction(angle: float) -> str:
    if angle < 60:
        return "left"
    if angle > 120:
        return "right"
    return "front"


if __name__ == "__main__":
    asyncio.run(RobotServer().run())
