"""Draws assets/fx/*.png and assets/props/*.png. Run: uv run --with pillow python tools/make_fx.py

Rules, taken from the 0x72 frames: 1 art pixel = 1 image pixel, alpha is 0 or 255,
#222222 outlines, #fdf7ed highlights. Sheets are horizontal strips.
Tintable sheets have two rows: row 0 is multiplied by the damage-type colour in game,
row 1 (hot core and outline) is drawn over it untinted.
"""
import math
import os
import random

from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "fx")
INK = (0x22, 0x22, 0x22, 255)
HOT = (0xFD, 0xF7, 0xED, 255)
RED = (0xDA, 0x4E, 0x38, 255)
FULL = (255, 255, 255, 255)
SHADE = (0xA8, 0xA8, 0xA8, 255)
DUST_LIGHT = (0xD3, 0xBF, 0xA9, 255)
DUST_DARK = (0x77, 0x5C, 0x55, 255)


def strip(w, h, frames, rows, paint):
    """paint(frame, x, y) -> (tinted, core) colours or None."""
    img = Image.new("RGBA", (w * frames, h * rows))
    for f in range(frames):
        for y in range(h):
            for x in range(w):
                for row, col in enumerate(paint(f, x, y)[:rows]):
                    if col:
                        img.putpixel((f * w + x, row * h + y), col)
    return img


def slash():
    """Swing arc, origin at the left centre, sweeping top to bottom. Outer radius 25 px = 75 units."""
    # sweep start, sweep end (degrees), widest thickness, bright core
    spec = [(-56, 0, 6, True), (-56, 56, 8, True), (-34, 56, 5, False), (4, 56, 2, False)]

    def paint(f, x, y):
        a0, a1, thick, core = spec[f]
        dx, dy = x + 0.5, y - 23.5
        r, a = math.hypot(dx, dy), math.degrees(math.atan2(dy, dx))
        if not a0 <= a <= a1:
            return None, None
        u = (a - a0) / (a1 - a0)  # 0 = tail, 1 = leading edge
        width = thick * min(1.0, u * 1.6 + 0.12) * min(1.0, (1.0 - u) * 5.0 + 0.3)
        depth = 25.0 - r
        if not 0 <= depth < width:
            return None, None
        if f == 3 and (x // 2 + y // 2) % 3 == 0:
            return None, None  # breaks up as it goes
        hot = core and u > 0.3 and 1.0 <= depth < width * 0.45
        return (FULL if depth < width * 0.6 else SHADE), (HOT if hot else None)

    return strip(26, 48, 4, 2, paint)


def blob_frames(w, h, frames, shape):
    """shape(frame) -> list of (cx, cy, r); returns a tester for the union."""
    blobs = [shape(f) for f in range(frames)]
    return lambda f, x, y, grow=0.0: any(
        math.hypot(x + 0.5 - cx, y + 0.5 - cy) <= r + grow for cx, cy, r in blobs[f])


def muzzle():
    """Four-point flash leaning forward (+X), origin at the left centre."""
    spec = [(5, 9, 3.6), (4, 14, 3.0), (6, 9, 1.4)]  # centre x, forward spike, body radius

    def inside(f, x, y, s):
        cx, reach, body = spec[f]
        dx, dy = x + 0.5 - cx, y - 7.5
        lim = reach - 4 if dx > 0 else 4
        side = 6 if f == 1 else 5
        spike = abs(dx) / max(lim * s, 0.1) + abs(dy) / (2.6 * s) <= 1
        cross = abs(dx) / (1.8 * s) + abs(dy) / (side * s) <= 1
        return spike or cross or math.hypot(dx, dy) <= body * s

    def paint(f, x, y):
        if not inside(f, x, y, 1.0):
            return None, None
        return FULL, (HOT if f < 2 and inside(f, x, y, 0.62) else None)

    return strip(16, 16, 3, 2, paint)


def spark():
    """Fan of streaks flying toward +X from the hit point at the left centre."""
    rays = [(-52, 0.7), (-24, 1.0), (4, 1.25), (30, 0.95), (58, 0.65)]
    spans = [(0, 5), (2, 9), (6, 12), (10, 13)]
    imgs = Image.new("RGBA", (16 * 4, 32))
    for f, (s0, s1) in enumerate(spans):
        for deg, k in rays:
            c, s = math.cos(math.radians(deg)), math.sin(math.radians(deg))
            for i in range(int(s0 * k * 2), int(s1 * k * 2) + 1):
                x, y = int(1 + c * i / 2), int(8 + s * i / 2)
                if 0 <= x < 16 and 0 <= y < 16:
                    tip = i / 2 > (s0 + (s1 - s0) * 0.5) * k
                    imgs.putpixel((f * 16 + x, y), FULL if tip else SHADE)
                    if f < 2 and tip:
                        imgs.putpixel((f * 16 + x, 16 + y), HOT)
        if f == 0:
            for x in range(0, 4):
                for y in range(6, 10):
                    imgs.putpixel((x, y), FULL)
                    imgs.putpixel((x, 16 + y), HOT)
    return imgs


def dust():
    """Outlined puff that swells, splits and thins. Not tinted."""
    shapes = [
        [(8, 11, 2.6)],
        [(6, 10.5, 3.0), (10, 10.5, 2.6), (8, 8.5, 2.6)],
        [(4.5, 10, 2.6), (11.5, 10, 2.4), (8, 7, 2.6)],
        [(3.5, 9, 1.7), (12.5, 8.5, 1.6), (8, 5, 1.7)],
        [(3, 7.5, 0.8), (13, 7, 0.8), (8, 3.5, 0.8)],
    ]
    hit = blob_frames(16, 16, 5, lambda f: shapes[f])

    def paint(f, x, y):
        if hit(f, x, y):
            return (DUST_LIGHT if hit(f, x + 1, y + 1.5) and f < 4 else DUST_DARK), None
        return (INK if f < 3 and hit(f, x, y, 0.9) else None), None

    return strip(16, 16, 5, 1, paint)


def scuff():
    """Three flat floor marks. Tinted dark in game, so they are plain greys."""
    rng = random.Random(72)
    marks = []
    for _ in range(3):
        blobs = [(8, 8, 3.4)]
        for i in range(6):
            a, d = i * math.tau / 6 + rng.uniform(-0.4, 0.4), rng.uniform(3.2, 6.2)
            blobs.append((8 + math.cos(a) * d, 8 + math.sin(a) * d * 0.7, rng.uniform(0.8, 2.0)))
        marks.append(blobs)
    hit = blob_frames(16, 16, 3, lambda f: marks[f])

    def paint(f, x, y):
        if not hit(f, x, y):
            return None, None
        return (SHADE if hit(f, x, y + 1) and hit(f, x, y - 1) else FULL), None

    return strip(16, 16, 3, 1, paint)


def crosshair():
    """Mouse cursor: broken ring, four ticks and a centre dot. Saved at 3x, as the OS never scales it."""
    size, mid = 17, 8
    lit = {}
    for y in range(size):
        for x in range(size):
            dx, dy = abs(x - mid), abs(y - mid)
            if min(dx, dy) == 0 and 4 <= max(dx, dy) <= 7:
                lit[x, y] = HOT  # ticks
            elif 4.6 <= math.hypot(dx, dy) < 5.6 and min(dx, dy) >= 2:
                lit[x, y] = HOT  # ring, open around the ticks
    lit[mid, mid] = RED
    img = Image.new("RGBA", (size, size))
    for x, y in lit:
        for ox, oy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            if (x + ox, y + oy) not in lit:
                img.putpixel((x + ox, y + oy), INK)
    for at, col in lit.items():
        img.putpixel(at, col)
    return img.resize((size * 3, size * 3), Image.NEAREST)


PAL = {"#": INK, "w": HOT, "r": (0x9F, 0x29, 0x4E, 255), "R": RED, "g": (0xFA, 0xCB, 0x3E, 255),
       "o": (0xEE, 0x8E, 0x2E, 255), "s": DUST_LIGHT, ".": None}


def cards():
    """Gambler's cards: back, winning coin, losing skull."""
    faces = [
        ["wrrrrrrrw", "wrgrrrgrw", "wrrrrrrrw", "wrrrgrrrw", "wrrgRgrrw", "wrgRRRgrw", "wrrgRgrrw", "wrrrgrrrw", "wrrrrrrrw", "wrgrrrgrw", "wrrrrrrrw"],
        ["wgwwwwwww", "wwwwwwwww", "www###www", "ww#ggg#ww", "w#gwggo#w", "w#ggggo#w", "w#ggggo#w", "ww#goo#ww", "www###www", "wwwwwwwww", "wwwwwwwgw"],
        ["wRwwwwwww", "wwwwwwwww", "ww#####ww", "w#sssss#w", "w###s###w", "w###s###w", "w#ss#ss#w", "ww#sss#ww", "ww#s#s#ww", "wwwwwwwww", "wwwwwwwRw"],
    ]
    img = Image.new("RGBA", (33, 15))
    for f, rows in enumerate(faces):
        top, side = ".#########.", "#wwwwwwwww#"
        full = [top, side] + ["#" + r + "#" for r in rows] + [side, top]
        stamp(img, f * 11, full)
    return img


def charm_token():
    """The altar's gift: a gold amulet with a red stone."""
    img = Image.new("RGBA", (11, 13))
    stamp(img, 0, ["...#####...", "..#g###g#..", "..#g#.#g#..", "...#g#g#...", "..#######..", ".#ggggggo#.", "#gg#####go#",
                   "#g#RRRr#go#", "#g#RwRr#go#", "#g#RRrr#go#", "#gg#####go#", ".#goooooo#.", "..#######.."])
    return img


def sleep_z():
    img = Image.new("RGBA", (7, 7))
    stamp(img, 0, ["#######", "#wwwww#", "####w##", "##ww###", "#ww####", "#wwwww#", "#######"])
    return img


WOOD = (0x8F, 0x40, 0x29, 255)
WOOD_LIGHT = (0xC5, 0x60, 0x25, 255)
IRON = (0x54, 0x54, 0x54, 255)
IRON_DARK = (0x3F, 0x3F, 0x3F, 255)
STEEL = (0xB6, 0xCB, 0xCF, 255)
WATER = (0x72, 0xD6, 0xCE, 255)
WATER_DARK = (0x41, 0x70, 0x89, 255)


def outlined(w, h, rects):
    """Filled rects (x, y, w, h, colour), later ones on top, with an ink outline around the lot."""
    img = Image.new("RGBA", (w, h))
    for x0, y0, rw, rh, col in rects:
        for x in range(x0, x0 + rw):
            for y in range(y0, y0 + rh):
                img.putpixel((x, y), col)
    solid = {(x, y) for x in range(w) for y in range(h) if img.getpixel((x, y))[3]}
    for x, y in solid:
        for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if n not in solid and 0 <= n[0] < w and 0 <= n[1] < h:
                img.putpixel(n, INK)
    return img


def anvil():
    return outlined(20, 19, [
        (1, 2, 4, 1, IRON), (3, 3, 2, 1, IRON_DARK),  # horn
        (5, 1, 14, 3, IRON), (5, 1, 14, 1, STEEL), (15, 2, 4, 2, IRON_DARK),
        (8, 4, 7, 2, IRON_DARK), (6, 6, 11, 3, IRON), (6, 6, 11, 1, STEEL), (13, 7, 4, 2, IRON_DARK),
        (5, 10, 13, 8, WOOD), (5, 10, 13, 2, WOOD_LIGHT), (7, 13, 1, 4, INK), (12, 14, 1, 4, INK), (15, 12, 1, 3, INK),
    ])


def grindstone():
    """Four frames of a stone wheel turning in a wooden stand."""
    sheet = Image.new("RGBA", (80, 19))
    for f in range(4):
        rects = []
        for x in range(20):
            for y in range(19):
                dx, dy = x - 9.5, y - 7.5
                r = math.hypot(dx, dy)
                if r <= 6.6:
                    turn = (math.degrees(math.atan2(dy, dx)) + f * 22.5) % 90  # pits repeat every quarter turn
                    col = DUST_DARK if (3.4 < r < 5.6 and turn < 20) or dx + dy > 6.4 else DUST_LIGHT
                    rects.append((x, y, 1, 1, HOT if r > 5.6 and dx + dy < -5 else col))
        rects += [(2, 14, 16, 4, WOOD), (2, 14, 16, 1, WOOD_LIGHT), (4, 16, 12, 1, INK),
                  (8, 7, 4, 7, WOOD), (8, 7, 1, 7, WOOD_LIGHT), (9, 8, 2, 2, STEEL)]
        sheet.paste(outlined(20, 19, rects), (f * 20, 0))
    return sheet


def bucket():
    return outlined(15, 14, [
        (2, 3, 11, 10, WOOD), (4, 3, 2, 10, WOOD_LIGHT), (9, 3, 1, 10, INK), (6, 3, 1, 10, INK),
        (2, 6, 11, 1, IRON), (2, 10, 11, 1, IRON), (3, 6, 2, 1, STEEL), (3, 10, 2, 1, STEEL),
        (1, 2, 13, 2, WOOD_LIGHT), (2, 1, 11, 2, WATER_DARK), (3, 1, 7, 1, WATER), (4, 1, 2, 1, HOT),
    ])


def stamp(img, x0, rows):
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if PAL[ch]:
                img.putpixel((x0 + x, y), PAL[ch])


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, make in {"slash_arc": slash, "muzzle_flash": muzzle, "impact_spark": spark,
                       "dust_puff": dust, "floor_scuff": scuff, "crosshair": crosshair,
                       "cards": cards, "charm_token": charm_token, "sleep_z": sleep_z,
                       "../props/anvil": anvil, "../props/grindstone": grindstone, "../props/bucket": bucket}.items():
        image = make()
        assert set(image.getchannel("A").tobytes()) <= {0, 255}
        image.save(os.path.join(OUT, name + ".png"))
        print(name, image.size)
