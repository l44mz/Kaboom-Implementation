"""How the robot reads the backend's KABOOM news (no camera or screen libraries here,
so it is easy to test).

The rule is the backend's (KaboomRule): going Away twice, or Distracted four times,
starts a 3-second warning. Back to Focused in time saves Sparky; otherwise Sparky
explodes and the session ends, with the coins earned so far.
"""


def show_kaboom(face, reply: dict) -> str | None:
    """Shows on the face what a backend reply says about the KABOOM.
    Returns "exploded", "warning" or None (no warning)."""
    if reply.get("explosionTriggered"):
        if face is not None:
            face.explode()
        return "exploded"
    if reply.get("kaboomWarning"):
        if face is not None:
            face.warn()
        return "warning"
    if face is not None:
        face.cancel_warning()
    return None
