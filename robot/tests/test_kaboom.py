"""Tests for the KABOOM on the robot: the 3-2-1 warning, the explosion frames, and
how the session loop reads the backend's replies."""

import pytest

from kaboom_robot.kaboom import show_kaboom


class FakeFace:
    """Writes down what the session loop asked the screen to show."""

    def __init__(self):
        self.calls = []

    def warn(self):
        self.calls.append("warn")

    def cancel_warning(self):
        self.calls.append("cancel")

    def explode(self):
        self.calls.append("explode")


def test_warning_counts_3_2_1_and_stays_on_1():
    pytest.importorskip("PIL")  # the screen drawing needs Pillow
    from kaboom_robot.display.kaboom_scenes import warning_number

    assert [warning_number(s) for s in (0.0, 0.9, 1.0, 2.5, 3.0, 5.0)] == [3, 3, 2, 1, 1, 1]


def test_warning_and_explosion_frames_fit_the_screen():
    pytest.importorskip("PIL")
    from kaboom_robot.display.face import FaceAnimator, FaceRenderer
    from kaboom_robot.display.kaboom_scenes import EXPLOSION_S, render_explosion, render_warning

    face = FaceAnimator("away", seed=1).frame(0.0)
    assert render_warning(face, 1.5).size == (480, 320)

    renderer = FaceRenderer(supersample=1)
    for seconds in (0.0, 0.3, 1.0, EXPLOSION_S / 2, EXPLOSION_S):
        assert render_explosion(seconds, renderer).size == (480, 320)


def test_explosion_starts_with_a_white_flash():
    pytest.importorskip("PIL")
    from kaboom_robot.display.face import FaceRenderer
    from kaboom_robot.display.kaboom_scenes import render_explosion

    frame = render_explosion(0.0, FaceRenderer(supersample=1))
    assert frame.getpixel((5, 5)) == (255, 255, 255)


def test_backend_replies_drive_the_face():
    face = FakeFace()
    assert show_kaboom(face, {"kaboomWarning": True, "explosionTriggered": False}) == "warning"
    assert show_kaboom(face, {"kaboomWarning": False, "explosionTriggered": False}) is None
    assert show_kaboom(face, {"kaboomWarning": False, "explosionTriggered": True}) == "exploded"
    assert face.calls == ["warn", "cancel", "explode"]


def test_replies_work_without_a_screen():
    assert show_kaboom(None, {"explosionTriggered": True}) == "exploded"
