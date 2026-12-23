"""Draw the theme backgrounds in HoneyLedger/Media/Art (all original).

Run:  pip install numpy cairocffi  &&  python tools/make_art.py
Output: 512x512 uncompressed 32-bit TGA, a format the game reads. The window (480x532)
stretches them slightly. They stay faint on purpose: text has to remain readable.
"""
import math, os, random, struct
import cairocffi as cairo
import numpy as np

S = 512
OUT = os.path.join(os.path.dirname(__file__), "..", "HoneyLedger", "Media", "Art")


def cyber(c):
    horizon = 372
    sun = cairo.LinearGradient(0, 250, 0, horizon)               # striped sun
    sun.add_color_stop_rgba(0, 1, .85, .25, .36)
    sun.add_color_stop_rgba(1, 1, .1, .6, .36)
    c.save()
    c.rectangle(0, 0, S, horizon); c.clip()
    c.arc(256, horizon, 105, 0, 2 * math.pi); c.set_source(sun); c.fill()
    c.set_operator(cairo.OPERATOR_CLEAR)
    for i in range(6):
        c.rectangle(0, 300 + i * 13, S, 2 + i * 1.3); c.fill()
    c.restore()
    c.set_line_width(1.4)                                        # perspective grid
    for i in range(-16, 17):
        c.move_to(256 + i * 14, horizon); c.line_to(256 + i * 85, S)
    c.set_source_rgba(0, .9, 1, .33); c.stroke()
    for i in range(9):
        y = horizon + (S - horizon) * (i / 8) ** 2
        c.move_to(0, y); c.line_to(S, y)
    c.set_source_rgba(1, .15, .75, .45); c.stroke()
    rng = random.Random(7)
    for _ in range(45):                                          # digital rain
        x, y, h = rng.uniform(0, S), rng.uniform(0, 330), rng.uniform(5, 28)
        c.rectangle(x, y, 1.5, h); c.set_source_rgba(0, .9, 1, rng.uniform(.06, .2)); c.fill()


def heart(c, x, y, s, a):
    c.save(); c.translate(x, y); c.rotate(a); c.scale(s, s)
    c.move_to(0, .9); c.curve_to(-1.5, -.2, -.8, -1.1, 0, -.4); c.curve_to(.8, -1.1, 1.5, -.2, 0, .9)
    c.restore()


def star(c, x, y, s, a):
    for i in range(10):
        r = s if i % 2 == 0 else s * .48
        t = a + i * math.pi / 5 - math.pi / 2
        (c.move_to if i == 0 else c.line_to)(x + r * math.cos(t), y + r * math.sin(t))
    c.close_path()


def flower(c, x, y, s, a):
    for i in range(5):                                           # cherry blossom
        c.save(); c.translate(x, y); c.rotate(a + i * 2 * math.pi / 5)
        c.move_to(0, 0); c.curve_to(-.55 * s, -.35 * s, -.46 * s, -.95 * s, -.14 * s, -s)
        c.line_to(0, -.78 * s); c.line_to(.12 * s, -s); c.curve_to(.46 * s, -.95 * s, .55 * s, -.35 * s, 0, 0)
        c.restore()


def kawaii(c):
    rng = random.Random(11)
    done = []
    colors = [(1, .55, .78), (1, .75, .88), (.78, .62, 1), (1, .87, .55)]
    for _ in range(900):
        x, y, s = rng.uniform(0, S), rng.uniform(0, S), rng.uniform(8, 22)
        if any((x - a) ** 2 + (y - b) ** 2 < (s + r + 16) ** 2 for a, b, r in done):
            continue
        done.append((x, y, s))
        rng.choice((heart, star, flower, flower))(c, x, y, s, rng.uniform(-.5, .5))
        c.set_source_rgba(*rng.choice(colors), .08 + .18 * y / S)
        c.fill()


def rainbow(c):
    bands = [(1, .3, .35), (1, .6, .2), (1, .9, .3), (.35, .9, .45), (.3, .7, 1), (.65, .45, 1)]
    c.set_line_width(19)
    for i, b in enumerate(bands):
        c.arc(S, S, 400 - i * 19, math.pi, 1.5 * math.pi)
        c.set_source_rgba(*b, .26); c.stroke()
    rng = random.Random(5)
    for _ in range(38):
        star(c, rng.uniform(0, S), rng.uniform(0, S), rng.uniform(2, 6), rng.uniform(0, 1))
        c.set_source_rgba(1, 1, 1, rng.uniform(.1, .35)); c.fill()


for draw in (cyber, kawaii, rainbow):
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, S, S)
    draw(cairo.Context(surf))
    surf.flush()
    px = np.frombuffer(bytes(surf.get_data()), np.uint8).reshape(S, S, 4).astype(float)   # BGRA, premultiplied
    a = px[:, :, 3:]
    px[:, :, :3] = np.where(a > 0, px[:, :, :3] * 255 / np.maximum(a, 1), 0)
    data = np.clip(px + .5, 0, 255).astype(np.uint8)
    path = os.path.join(OUT, draw.__name__ + ".tga")
    with open(path, "wb") as f:
        f.write(struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, S, S, 32, 8))   # rows bottom to top
        f.write(data[::-1].tobytes())
    print(path, os.path.getsize(path))
