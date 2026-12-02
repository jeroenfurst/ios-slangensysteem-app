"""Generate the brand assets: app icon, in-app logo and color sets. Standard library only.

Run: python scripts/generate_assets.py   (takes ~1 minute; output is deterministic)
Design rationale and the palette live in docs/DESIGN.md. Change colors here, not in Xcode.
"""
from pathlib import Path
import json
import math
import struct
import zlib

ROOT = Path(__file__).resolve().parents[1]
CATALOG = ROOT / "Resources/Assets.xcassets"

# name: (light, dark). Hex sRGB. AccentColor is the global tint (buttons, selection).
PALETTE = {
    "AccentColor": ("#D9531E", "#FF7A3D"),   # basketball orange
    "BrandInk": ("#14263D", "#E7EDF5"),      # navy text/badges, light in dark mode
    "BrandNight": ("#14263D", "#0B1626"),    # hero header and game mode background
    "BrandBackground": ("#FBF4EA", "#0F1C2E"),  # warm court floor
    "BrandSurface": ("#FFFFFF", "#18293F"),  # cards
    "BrandIn": ("#1F8A57", "#43C98B"),       # player comes on
    "BrandOut": ("#C2412F", "#FF7466"),      # player goes off / injury
    "BrandStar": ("#E9A100", "#FFC233"),     # rating stars
}

NAVY = (0x14, 0x26, 0x3D)
ORANGE = (0xEE, 0x6A, 0x24)
ORANGE_LIGHT = (0xFF, 0x9A, 0x55)
SEAM = (0x8F, 0x33, 0x0C)
CREAM = (0xFF, 0xF4, 0xE2)


def hex_rgb(value):
    return tuple(int(value[i:i + 2], 16) for i in (1, 3, 5))


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def coverage(distance, scale):
    """Anti-aliased coverage of a shape whose signed distance (in design units) is `distance`."""
    return max(0.0, min(1.0, 0.5 - distance * scale))


def arc_distance(x, y, cx, cy, r, start, end):
    """Distance to a circular arc from angle `start` to `end` (radians, y down, increasing clockwise)."""
    angle = math.atan2(y - cy, x - cx)
    span = (end - start) % math.tau
    offset = (angle - start) % math.tau
    if offset <= span:
        return abs(math.hypot(x - cx, y - cy) - r)
    ends = [(cx + r * math.cos(a), cy + r * math.sin(a)) for a in (start, end)]
    return min(math.hypot(x - ex, y - ey) for ex, ey in ends)


# Logo geometry in a 1024 design space. The "S" is two arcs: the snake line of the rotation.
BALL = (512, 512, 372)
UPPER = (512, 392, 122, math.radians(-30), math.radians(-270))
LOWER = (512, 636, 122, math.radians(-90), math.radians(150))
HEAD = (512 + 122 * math.cos(math.radians(-30)) + 8, 392 + 122 * math.sin(math.radians(-30)) - 6, 50)
EYE = (HEAD[0] + 12, HEAD[1] - 14, 11)
SNAKE_HALF_WIDTH = 34


def upper_arc(x, y):
    cx, cy, r, start, end = UPPER
    # The upper bowl runs counter-clockwise from -30 deg over the top to +90 deg (= -270 deg).
    return arc_distance(x, y, cx, cy, r, end, start)


def lower_arc(x, y):
    cx, cy, r, start, end = LOWER
    return arc_distance(x, y, cx, cy, r, start, end)


def logo_pixel(x, y, scale, background):
    """Color and alpha at design coordinates (x, y). `background` None = transparent."""
    bx, by, br = BALL
    ball_d = math.hypot(x - bx, y - by) - br
    ball = coverage(ball_d, scale)
    color = background if background else (0, 0, 0)
    alpha = 1.0 if background else 0.0
    if ball > 0:
        # Soft highlight towards the upper left.
        light = max(0.0, 1 - math.hypot(x - 380, y - 360) / 520)
        ball_color = mix(ORANGE, ORANGE_LIGHT, light * 0.55)
        seams = min(
            abs(y - by) if abs(x - bx) < br else 1e9,
            abs(math.hypot(x - (bx - 600), y - by) - 470),
            abs(math.hypot(x - (bx + 600), y - by) - 470),
        ) - 9
        ball_color = mix(ball_color, SEAM, coverage(seams, scale) * 0.9)
        color = mix(color, ball_color, ball) if background else ball_color
        alpha = max(alpha, ball)
    snake_d = min(upper_arc(x, y), lower_arc(x, y)) - SNAKE_HALF_WIDTH
    head_d = math.hypot(x - HEAD[0], y - HEAD[1]) - HEAD[2]
    body = min(snake_d, head_d)
    # Navy outline keeps the cream snake readable on orange and at tiny sizes.
    outline = coverage(body - 10, scale)
    if outline > 0:
        color = mix(color, NAVY, outline) if alpha > 0 else NAVY
        alpha = max(alpha, outline)
    fill = coverage(body, scale)
    if fill > 0:
        color = mix(color, CREAM, fill)
    eye = coverage(math.hypot(x - EYE[0], y - EYE[1]) - EYE[2], scale)
    if eye > 0:
        color = mix(color, NAVY, eye)
    return color, alpha


def render(size, background, margin=0):
    """Render the 1024 design space, or a crop `margin` units in from each edge."""
    scale = size / (1024 - 2 * margin)
    rows = bytearray()
    for py in range(size):
        rows.append(0)
        y = margin + (py + 0.5) / scale
        for px in range(size):
            x = margin + (px + 0.5) / scale
            color, alpha = logo_pixel(x, y, scale, background)
            rgb = [max(0, min(255, round(c))) for c in color]
            rows.extend(rgb if background else rgb + [round(alpha * 255)])
    return png(size, rows, alpha=background is None)


def png(size, rows, alpha):
    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)
    header = struct.pack(">IIBBBBB", size, size, 8, 6 if alpha else 2, 0, 0, 0)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", zlib.compress(bytes(rows), 9)) + chunk(b"IEND", b"")


def write_json(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8", newline="\n")


def color_set(light, dark):
    def component(value):
        r, g, b = hex_rgb(value)
        return {"color-space": "srgb", "components": {"red": f"0x{r:02X}", "green": f"0x{g:02X}", "blue": f"0x{b:02X}", "alpha": "1.000"}}
    return {
        "colors": [
            {"idiom": "universal", "color": component(light)},
            {"idiom": "universal", "appearances": [{"appearance": "luminosity", "value": "dark"}], "color": component(dark)},
        ],
        "info": {"author": "xcode", "version": 1},
    }


def main():
    info = {"info": {"author": "xcode", "version": 1}}
    write_json(CATALOG / "Contents.json", info)
    for name, (light, dark) in PALETTE.items():
        write_json(CATALOG / f"{name}.colorset/Contents.json", color_set(light, dark))

    icon_dir = CATALOG / "AppIcon.appiconset"
    icon_dir.mkdir(parents=True, exist_ok=True)
    # App Store icons must be opaque: navy background behind the ball.
    (icon_dir / "AppIcon.png").write_bytes(render(1024, NAVY))
    write_json(icon_dir / "Contents.json", {"images": [{"filename": "AppIcon.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"}], **info})

    mark_dir = CATALOG / "BrandMark.imageset"
    mark_dir.mkdir(parents=True, exist_ok=True)
    (mark_dir / "BrandMark.png").write_bytes(render(384, None, margin=BALL[0] - BALL[2] - 4))
    write_json(mark_dir / "Contents.json", {"images": [{"filename": "BrandMark.png", "idiom": "universal", "scale": "3x"}], **info})
    print(f"Generated app icon, BrandMark and {len(PALETTE)} color sets")


if __name__ == "__main__":
    main()
