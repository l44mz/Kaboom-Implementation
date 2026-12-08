"""The KABOOM on the robot's screen: the 3-second warning and the explosion.

    render_warning(face_image, seconds_in)  -> the face with a red pulsing frame and 3, 2, 1
    render_explosion(seconds_in, renderer)  -> one frame of the explosion (EXPLOSION_S long)

The same rule as the app: going Away twice, or Distracted four times, starts a
3-second warning. Back to Focused in time saves Sparky; otherwise Sparky explodes
and the session ends.

Nothing here touches the hardware, so it runs on a laptop too:
    python -m kaboom_robot.display.kaboom_scenes       # saves kaboom_preview/*.png
"""

import math
import random

from PIL import Image, ImageDraw

from kaboom_robot.display.face import BACKGROUND, FaceRenderer
from kaboom_robot.display.pairing_screen import _center_text, _font

WARNING_S = 3.0      # the warning before the KABOOM (backend KaboomRule.WARNING)
EXPLOSION_S = 6.0    # how long the explosion plays on the screen

RED = (233, 75, 75)        # AppColors.away
YELLOW = (255, 225, 77)
ORANGE = (255, 138, 0)
DARK_RED = (90, 10, 0)
WHITE = (255, 255, 255)
SMOKE = (40, 8, 4)


def _mix(a, b, t):
    """Colour between a (t = 0) and b (t = 1)."""
    t = max(0.0, min(1.0, t))
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b, strict=True))


def _part(t, start, end):
    """0 before start, 1 after end, a straight line in between."""
    return max(0.0, min(1.0, (t - start) / (end - start)))


def warning_number(seconds_in: float) -> int:
    """3, 2, 1. Stays on 1 until the backend says KABOOM or saved."""
    return max(1, min(3, 3 - int(seconds_in)))


def render_warning(face: Image.Image, seconds_in: float) -> Image.Image:
    """The face, a red frame that pulses every second, and the big countdown number."""
    img = face.copy()
    draw = ImageDraw.Draw(img)
    w, h = img.size
    s = w / 480
    beat = 1 - (seconds_in - math.floor(seconds_in))  # 1 on each new number, then fades

    # Red frame: thick and bright on the beat.
    thick = round((8 + 14 * beat) * s)
    color = _mix((120, 20, 20), RED, beat)
    for i in range(thick):
        draw.rectangle([i, i, w - 1 - i, h - 1 - i], outline=color)

    # The number in a dark circle, in the top right corner, growing on the beat.
    r = (46 + 14 * beat * beat) * s
    cx, cy = w - 70 * s, 72 * s
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(20, 4, 4), outline=RED, width=round(5 * s))
    font = _font(int((62 + 18 * beat * beat) * s))
    number = str(warning_number(seconds_in))
    left, top, right, bottom = draw.textbbox((0, 0), number, font=font)
    draw.text((cx - (right - left) / 2 - left, cy - (bottom - top) / 2 - top), number,
              font=font, fill=WHITE)

    _center_text(draw, w / 2, h - 44 * s, "FOCUS NOW TO SAVE SPARKY!", _font(int(22 * s)), YELLOW)
    return img


# The same debris every time: a fixed seed.
_rng = random.Random(7)
_DEBRIS = [
    (_rng.uniform(0, 2 * math.pi), _rng.uniform(0.35, 1.1), _rng.uniform(4, 11),
     _rng.choice((YELLOW, ORANGE, RED, WHITE, (138, 143, 184))))
    for _ in range(40)
]


def _burst(cx, cy, outer, inner, squash=0.6, spikes=14, turn=0.0):
    """The points of a spiky comic "boom" shape."""
    pts = []
    for i in range(spikes * 2):
        r = outer if i % 2 == 0 else inner
        a = turn + i * math.pi / spikes
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r * squash))
    return pts


def render_explosion(seconds_in: float, renderer: FaceRenderer) -> Image.Image:
    """One frame of the explosion: flash, shock waves, debris, the X-eyed face
    shaking, then a comic burst with KABOOM! and "SESSION OVER"."""
    t = _part(seconds_in, 0, EXPLOSION_S)
    w, h = renderer.width, renderer.height
    s = w / 480
    cx, cy = w / 2, h / 2

    # Shaking: hard at first, calm after about 2.5 seconds.
    shake = 16 * (1 - _part(t, 0, 0.42))
    dx = math.sin(seconds_in * 55) * shake
    dy = math.cos(seconds_in * 43) * shake * 0.7

    # The exploded face, shifted by the shake, on a smoky red background.
    face = renderer.render("exploded", gaze=(dx / 3, dy / 3))
    smoke = _mix(BACKGROUND, SMOKE, _part(t, 0, 0.05))
    img = Image.new("RGB", (w, h), smoke)
    # Paste the face without its own background: lighter pixels only.
    mask = face.convert("L").point(lambda v: 255 if v > 60 else 0)
    img.paste(face, (round(dx), round(dy)), mask)
    draw = ImageDraw.Draw(img)

    # Three shock-wave rings, one after the other.
    for start, color in ((0.0, YELLOW), (0.07, ORANGE), (0.14, RED)):
        p = _part(t, start, start + 0.35)
        if 0 < p < 1:
            r = (1 - (1 - p) ** 2) * w * 0.75
            draw.ellipse([cx - r, cy - r, cx + r, cy + r], outline=_mix(color, smoke, p),
                         width=max(2, round((22 * (1 - p) + 2) * s)))

    # Debris flying out, falling a little, fading.
    p = _part(t, 0, 0.7)
    if p < 1:
        travel = 1 - (1 - p) ** 2
        for angle, speed, size, color in _DEBRIS:
            dist = w * 0.6 * speed * travel
            x = cx + math.cos(angle) * dist
            y = cy + math.sin(angle) * dist + 120 * s * p * p
            half = size * s / 2
            draw.rectangle([x - half, y - half * 0.6, x + half, y + half * 0.6],
                           fill=_mix(color, smoke, p))

    # The comic burst with KABOOM!, slamming in with a little bounce.
    grow = _part(t, 0.08, 0.22)
    if grow > 0:
        bounce = 1 + 0.25 * math.sin(grow * math.pi) if grow < 1 else 1.0
        size = 150 * s * grow * bounce
        by = cy + 52 * s
        turn = seconds_in * 0.3
        draw.polygon(_burst(cx, by, size, size * 0.68, turn=turn), fill=RED, outline=DARK_RED)
        draw.polygon(_burst(cx, by, size * 0.8, size * 0.55, turn=turn), fill=ORANGE)
        if grow >= 0.6:
            font = _font(int(54 * s * min(1.0, grow * bounce)))
            # Outline first (the text a few pixels off in every direction), then the fill.
            for ox in (-3, 0, 3):
                for oy in (-3, 0, 3):
                    _center_text(draw, cx + ox * s, by - 30 * s + oy * s, "KABOOM!", font, DARK_RED)
            _center_text(draw, cx, by - 30 * s, "KABOOM!", font, YELLOW)

    # "SESSION OVER" fades in at the top.
    news = _part(t, 0.45, 0.6)
    if news > 0:
        _center_text(draw, cx, 16 * s, "SESSION OVER", _font(int(26 * s)), _mix(smoke, WHITE, news))

    # Two white flashes: the big boom, then a smaller one.
    flash = max(1 - _part(t, 0, 0.07), 0.55 * (1 - _part(t, 0.12, 0.2)) if t >= 0.12 else 0.0)
    if flash > 0:
        img = Image.blend(img, Image.new("RGB", (w, h), WHITE), min(1.0, flash))
    return img


def main() -> None:
    """Saves a few frames of the warning and the explosion, to check the look."""
    from pathlib import Path

    from kaboom_robot.display.face import FaceAnimator

    out = Path("kaboom_preview")
    out.mkdir(exist_ok=True)
    animator = FaceAnimator("away", seed=1)
    for i, sec in enumerate((0.0, 0.5, 1.0, 2.0, 2.9)):
        render_warning(animator.frame(sec), sec).save(out / f"warning_{i}.png")
    renderer = FaceRenderer()
    for i, sec in enumerate((0.05, 0.3, 0.7, 1.0, 1.5, 2.5, 3.5, 5.5)):
        render_explosion(sec, renderer).save(out / f"explosion_{i}.png")
    print(f"Saved frames in {out}/")


if __name__ == "__main__":
    main()
