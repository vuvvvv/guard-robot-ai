
import os
import time
import threading
import logging
from http.server import BaseHTTPRequestHandler, HTTPServer

logger = logging.getLogger(__name__)

# Run detection every N frames to keep CPU load low on Pi
_DETECT_EVERY_N_FRAMES = 5

# PASCAL VOC classes for MobileNet-SSD (index → label)
_VOC_CLASSES = [
    "background", "aeroplane", "bicycle", "bird", "boat",
    "bottle", "bus", "car", "cat", "chair", "cow", "diningtable",
    "dog", "horse", "motorbike", "person", "pottedplant",
    "sheep", "sofa", "train", "tvmonitor",
]
# Subset we care about: living beings
_TARGET_CLASSES = {"person", "bird", "cat", "cow", "dog", "horse", "sheep"}

# MobileNet-SSD model paths (place these files next to this script on the Pi)
_MODEL_DIR = os.path.dirname(__file__)
_PROTO_PATH  = os.path.join(_MODEL_DIR, "MobileNetSSD_deploy.prototxt")
_MODEL_PATH  = os.path.join(_MODEL_DIR, "MobileNetSSD_deploy.caffemodel")
_DNN_CONF_THRESHOLD = 0.45


class CameraStream:
    def __init__(self, host: str = "0.0.0.0", port: int = 8080):
        self._host = host
        self._port = port
        self._frame: bytes | None = None
        self._lock = threading.Lock()
        self._running = False
        self._camera = None

        # Detection state — written by capture thread, read by server
        self._detected_objects: dict[str, int] = {}   # label → count
        self._detect_lock = threading.Lock()

    # ------------------------------------------------------------------ #
    # Public API                                                           #
    # ------------------------------------------------------------------ #

    def get_persons_detected(self) -> int:
        """Return person count for backwards-compatibility with server.py."""
        with self._detect_lock:
            return self._detected_objects.get("person", 0)

    def get_detected_objects(self) -> dict[str, int]:
        """Return a {label: count} snapshot of the most recent detection pass."""
        with self._detect_lock:
            return dict(self._detected_objects)

    def start(self) -> None:
        try:
            from picamera2 import Picamera2
            import cv2  # noqa: F401

            self._camera = Picamera2()
            cfg = self._camera.create_video_configuration(
                main={"size": (640, 480), "format": "RGB888"}
            )
            self._camera.configure(cfg)
            self._camera.start()
            time.sleep(2)  # warm-up — ov5647 needs a moment
            self._running = True

            threading.Thread(target=self._capture_loop, daemon=True).start()
            threading.Thread(target=self._serve, daemon=True).start()
            logger.info("Camera stream started on http://%s:%d", self._host, self._port)
        except Exception as exc:
            logger.error("Camera unavailable: %s", exc, exc_info=True)

    def _capture_loop(self) -> None:
        import cv2

        # HOG full-body detector
        hog = cv2.HOGDescriptor()
        hog.setSVMDetector(cv2.HOGDescriptor_getDefaultPeopleDetector())

        # Haar face detector — find haarcascades path across different OpenCV installs
        _cascade_file = "haarcascade_frontalface_default.xml"
        _cascade_path = None
        try:
            _cascade_path = cv2.data.haarcascades + _cascade_file
        except AttributeError:
            import os
            for _candidate in [
                f"/usr/share/opencv4/haarcascades/{_cascade_file}",
                f"/usr/share/opencv/haarcascades/{_cascade_file}",
                f"/usr/local/share/opencv4/haarcascades/{_cascade_file}",
            ]:
                if os.path.exists(_candidate):
                    _cascade_path = _candidate
                    break
            if _cascade_path is None:
                import subprocess
                result = subprocess.run(
                    ["find", "/usr", "-name", _cascade_file, "-type", "f"],
                    capture_output=True, text=True, timeout=5
                )
                found = result.stdout.strip().splitlines()
                if found:
                    _cascade_path = found[0]
        face_cascade = cv2.CascadeClassifier(_cascade_path) if _cascade_path else None
        if face_cascade is None or face_cascade.empty():
            logger.warning("Haar face cascade not found — face detection disabled")
            face_cascade = None

        # CLAHE for low-light enhancement — created once
        clahe = cv2.createCLAHE(clipLimit=3.0, tileGridSize=(8, 8))

        frame_count = 0
        # Persist last boxes so rectangle stays visible between detection frames
        last_boxes: list = []      # (x1, y1, x2, y2) in full-res coords
        last_label: str = "Person"

        while self._running:
            try:
                raw = self._camera.capture_array()
                bgr = cv2.cvtColor(raw, cv2.COLOR_RGB2BGR)
                h_full, w_full = bgr.shape[:2]

                frame_count += 1
                if frame_count % _DETECT_EVERY_N_FRAMES == 0:
                    small = cv2.resize(bgr, (320, 240))
                    gray_small = cv2.cvtColor(small, cv2.COLOR_BGR2GRAY)
                    gray_eq   = clahe.apply(gray_small)

                    boxes_this_frame: list = []
                    sx = w_full / 320
                    sy = h_full / 240

                    # ── 1. HOG full-body (good when person is far / full frame) ──
                    hog_boxes, _ = hog.detectMultiScale(
                        cv2.cvtColor(gray_eq, cv2.COLOR_GRAY2BGR),
                        winStride=(8, 8),
                        padding=(8, 8),
                        scale=1.05,
                    )
                    if hog_boxes is not None and len(hog_boxes) > 0:
                        for (x, y, w, h) in hog_boxes:
                            boxes_this_frame.append((
                                int(x * sx), int(y * sy),
                                int((x + w) * sx), int((y + h) * sy),
                            ))
                        last_label = "Person"

                    # ── 2. Haar face detector fallback (works for close-up faces) ──
                    if not boxes_this_frame and face_cascade is not None:
                        faces = face_cascade.detectMultiScale(
                            gray_eq,
                            scaleFactor=1.1,
                            minNeighbors=4,
                            minSize=(40, 40),
                        )
                        if faces is not None and len(faces) > 0:
                            for (x, y, w, h) in faces:
                                boxes_this_frame.append((
                                    int(x * sx), int(y * sy),
                                    int((x + w) * sx), int((y + h) * sy),
                                ))
                            last_label = "Person"

                    count = len(boxes_this_frame)
                    with self._detect_lock:
                        self._detected_objects = {"person": count} if count else {}

                    last_boxes = boxes_this_frame if count > 0 else []

                # Draw persisted boxes on every frame (no flicker between detections)
                for (x1, y1, x2, y2) in last_boxes:
                    cv2.rectangle(bgr, (x1, y1), (x2, y2), (0, 255, 0), 2)
                    cv2.putText(
                        bgr, last_label,
                        (x1, max(y1 - 8, 16)),
                        cv2.FONT_HERSHEY_SIMPLEX,
                        0.6, (0, 255, 0), 2,
                    )

                ok, jpeg = cv2.imencode(
                    ".jpg", bgr, [cv2.IMWRITE_JPEG_QUALITY, 70]
                )
                if ok:
                    with self._lock:
                        self._frame = jpeg.tobytes()
            except Exception as exc:
                logger.error("Frame capture error: %s", exc)
                time.sleep(1)
            time.sleep(0.1)   # ~10 fps

    def _get_frame(self) -> bytes | None:
        with self._lock:
            return self._frame

    def _serve(self) -> None:
        stream = self

        class Handler(BaseHTTPRequestHandler):
            def do_GET(self):
                if self.path.startswith("/snapshot"):
                    self._snapshot()
                elif self.path.startswith("/stream"):
                    self._mjpeg()
                else:
                    self.send_response(404)
                    self.end_headers()

            def _snapshot(self):
                frame = stream._get_frame()
                if not frame:
                    self.send_response(503)
                    self.end_headers()
                    return
                self.send_response(200)
                self.send_header("Content-Type", "image/jpeg")
                self.send_header("Content-Length", str(len(frame)))
                self.send_header("Access-Control-Allow-Origin", "*")
                self.send_header("Cache-Control", "no-cache")
                self.end_headers()
                self.wfile.write(frame)

            def _mjpeg(self):
                self.send_response(200)
                self.send_header(
                    "Content-Type",
                    "multipart/x-mixed-replace; boundary=frame",
                )
                self.send_header("Access-Control-Allow-Origin", "*")
                self.end_headers()
                try:
                    while True:
                        frame = stream._get_frame()
                        if frame:
                            self.wfile.write(
                                b"--frame\r\nContent-Type: image/jpeg\r\n\r\n"
                                + frame
                                + b"\r\n"
                            )
                        time.sleep(0.1)
                except Exception:
                    pass

            def log_message(self, *_):
                pass

        try:
            HTTPServer((stream._host, stream._port), Handler).serve_forever()
        except Exception as exc:
            logger.error("Camera server error: %s", exc)

    def stop(self) -> None:
        self._running = False
        if self._camera:
            try:
                self._camera.stop()
            except Exception:
                pass
