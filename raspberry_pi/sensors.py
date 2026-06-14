import time
import logging
import threading
import RPi.GPIO as GPIO

logger = logging.getLogger(__name__)

TRIG_PIN = 23
ECHO_PIN = 24
OT1_PIN  = 17   # LD2420 OT1 = presence detected
OT2_PIN  = 27   # LD2420 OT2 = motion detected

ECHO_TIMEOUT_S = 0.05   # max time to wait for echo pulse

# LD2420 UART — connect LD2420 TX → Pi GPIO15 (RXD, /dev/serial0)
# Leave LD2420_UART_PORT = None if TX wire is not connected yet
LD2420_UART_PORT = "/dev/serial0"
LD2420_BAUD     = 256000


class SensorManager:
    def __init__(self):
        self._enabled = False
        self._ld2420_distance: float = -1.0
        self._ld2420_lock = threading.Lock()
        self._uart_thread: threading.Thread | None = None
        self._uart_running = False

        GPIO.setmode(GPIO.BCM)
        GPIO.setwarnings(False)

        GPIO.setup(TRIG_PIN, GPIO.OUT, initial=GPIO.LOW)
        GPIO.setup(ECHO_PIN, GPIO.IN)
        # LD2420 OT1/OT2 are push-pull 3.3V outputs — pull-down keeps pins stable when idle
        GPIO.setup(OT1_PIN,  GPIO.IN, pull_up_down=GPIO.PUD_DOWN)
        GPIO.setup(OT2_PIN,  GPIO.IN, pull_up_down=GPIO.PUD_DOWN)

        self._start_uart_reader()

    # ------------------------------------------------------------------
    # LD2420 UART distance reader (background thread)
    # ------------------------------------------------------------------

    def _start_uart_reader(self) -> None:
        """Start background thread to parse LD2420 UART distance frames."""
        try:
            import serial as _serial  # pyserial
            _serial.Serial  # confirm import works
        except Exception:
            logger.warning("pyserial not installed — LD2420 UART distance disabled")
            return

        self._uart_running = True
        self._uart_thread = threading.Thread(
            target=self._uart_loop, daemon=True, name="ld2420-uart"
        )
        self._uart_thread.start()

    def _uart_loop(self) -> None:
        """
        Parse LD2420 simple output frames.
        The LD2420 default UART format sends ASCII lines like:
            "dist: 123\r\n"   (distance in cm)
        Adjust parsing below if your firmware sends binary frames.
        """
        import serial
        try:
            ser = serial.Serial(LD2420_UART_PORT, LD2420_BAUD, timeout=1)
            logger.info("LD2420 UART opened on %s", LD2420_UART_PORT)
        except Exception as exc:
            logger.warning("LD2420 UART open failed: %s", exc)
            return

        buf = b""
        while self._uart_running:
            try:
                chunk = ser.read(64)
                if not chunk:
                    continue
                buf += chunk
                while b"\n" in buf:
                    line, buf = buf.split(b"\n", 1)
                    text = line.decode(errors="ignore").strip()
                    # Accept "dist: 123" or just "123"
                    parts = text.replace("dist:", "").replace("cm", "").strip()
                    try:
                        dist = float(parts)
                        with self._ld2420_lock:
                            self._ld2420_distance = round(dist, 1)
                    except ValueError:
                        pass
            except Exception as exc:
                logger.error("LD2420 UART read error: %s", exc)
                time.sleep(1)

        ser.close()

    def get_ld2420_distance(self) -> float:
        """Return last distance reported by LD2420 UART, or -1 if unavailable."""
        with self._ld2420_lock:
            return self._ld2420_distance

    # ------------------------------------------------------------------
    # Enable / disable
    # ------------------------------------------------------------------

    def enable(self) -> None:
        self._enabled = True

    def disable(self) -> None:
        self._enabled = False

    # ------------------------------------------------------------------
    # HC-SR04
    # ------------------------------------------------------------------

    def get_distance(self) -> float:
        """Return distance in cm, or -1 on timeout / disabled."""
        if not self._enabled:
            return -1.0

        # Trigger pulse
        GPIO.output(TRIG_PIN, GPIO.HIGH)
        time.sleep(1e-5)
        GPIO.output(TRIG_PIN, GPIO.LOW)

        deadline = time.monotonic() + ECHO_TIMEOUT_S

        # Wait for echo start
        while GPIO.input(ECHO_PIN) == GPIO.LOW:
            if time.monotonic() > deadline:
                return -1.0
        t_start = time.monotonic()

        # Wait for echo end
        while GPIO.input(ECHO_PIN) == GPIO.HIGH:
            if time.monotonic() > deadline:
                return -1.0
        t_end = time.monotonic()

        distance_cm = (t_end - t_start) * 17150   # speed of sound / 2
        return round(distance_cm, 1)

    # ------------------------------------------------------------------
    # LD2420
    # ------------------------------------------------------------------

    def get_presence(self) -> bool:
        """True when LD2420 OT1 is HIGH (push-pull, person present)."""
        return self._enabled and GPIO.input(OT1_PIN) == GPIO.HIGH

    def get_motion(self) -> bool:
        """True when LD2420 OT2 is HIGH (push-pull, motion detected)."""
        return self._enabled and GPIO.input(OT2_PIN) == GPIO.HIGH

    # ------------------------------------------------------------------

    def cleanup(self) -> None:
        GPIO.cleanup()
