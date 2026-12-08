"""Runs Sparky's animated face on the screen in a background thread.

Other code sets `face.expression` ("focused", "distracted", "away", "happy" or "exploded");
the thread keeps drawing and sending frames, so the face stays alive (blinking,
looking around) even while the camera or the network is busy.

While the robot is not paired, show_code("482913") shows the pairing code instead of the
face; clear_code() goes back to the face.

KABOOM: warn() shows the 3-second countdown over the face, cancel_warning() hides it,
and explode() plays the explosion (EXPLOSION_S long), then keeps the exploded face.
"""

import threading
import time

from kaboom_robot.display.face import EXPRESSIONS, FaceAnimator
from kaboom_robot.display.kaboom_scenes import EXPLOSION_S, render_explosion, render_warning
from kaboom_robot.display.pairing_screen import render_pairing


class FaceScreen(threading.Thread):
    def __init__(
        self,
        fps: float = 12.0,
        smooth: int = 1,
        rotation: str = "landscape",
        swap_red_blue: bool = False,
        invert_colors: bool = False,
        rs_invert: bool = False,
        delay: int = 1,
    ):
        super().__init__(daemon=True)
        # Imported here so the robot still runs on a computer without the screen library.
        from kaboom_robot.display.ili9486 import Ili9486

        self._screen = Ili9486(
            rotation=rotation,
            swap_red_blue=swap_red_blue,
            invert_colors=invert_colors,
            rs_invert=rs_invert,
            delay=delay,
        )
        self._animator = FaceAnimator("happy", supersample=smooth)
        self._fps = fps
        self._stop_event = threading.Event()
        self.expression = "happy"
        self.code = None  # the pairing code to show, or None to show the face
        self.warning_since = None  # when the KABOOM warning started, or None
        self.exploded_at = None  # when Sparky exploded, or None

    def set(self, expression: str) -> None:
        if expression in EXPRESSIONS:
            self.expression = expression

    def show_code(self, code: str) -> None:
        """Show the pairing code instead of the face."""
        self.code = code

    def clear_code(self) -> None:
        """Back to the face (after pairing)."""
        self.code = None

    def warn(self) -> None:
        """Start the 3-2-1 KABOOM warning (does nothing if it is already running)."""
        if self.warning_since is None:
            self.warning_since = time.monotonic()

    def cancel_warning(self) -> None:
        """Back in focus in time: hide the warning."""
        self.warning_since = None

    def explode(self) -> None:
        """Play the explosion, then show the exploded face."""
        self.warning_since = None
        if self.exploded_at is None:
            self.exploded_at = time.monotonic()
        self.expression = "exploded"

    def explosion_playing(self) -> bool:
        return self.exploded_at is not None and time.monotonic() - self.exploded_at < EXPLOSION_S

    def reset_kaboom(self) -> None:
        """A new session: no warning, no explosion."""
        self.warning_since = None
        self.exploded_at = None

    def run(self) -> None:
        try:
            while not self._stop_event.is_set():
                now = time.monotonic()
                if self.code:
                    self._screen.show(render_pairing(self.code, now))
                elif self.explosion_playing():
                    seconds_in = now - self.exploded_at
                    self._screen.show(render_explosion(seconds_in, self._animator.renderer))
                else:
                    self._animator.set_expression(self.expression)
                    frame = self._animator.frame(now)
                    if self.warning_since is not None:
                        frame = render_warning(frame, now - self.warning_since)
                    self._screen.show(frame)
                time.sleep(max(0.0, 1 / self._fps - (time.monotonic() - now)))
        except Exception as e:
            print(f"Face screen stopped: {e}")

    def stop(self) -> None:
        self._stop_event.set()
        self.join(timeout=2)
        self._screen.close()


def start_face_screen(**options):
    """Starts the face, or returns None (with a message) if the screen can't be used."""
    try:
        face = FaceScreen(**options)
    except Exception as e:
        print(f"No face on the screen ({e}). The robot keeps running without it.")
        return None
    face.start()
    return face