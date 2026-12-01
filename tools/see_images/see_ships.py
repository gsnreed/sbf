"""SVGs for the vessel pictures of the See catalogue (lights at night, day signals).

Vessels are drawn as line drawings in an oblique view (bow to the right, starboard side towards the
viewer) like the official pictures. Directional lights (masthead, side, stern, towing light) are
squares, all-round lights are circles. Only rect, circle, polygon, polyline, line and path with
solid fills/strokes and opacity are used (asset catalogue safe).
"""
import math
import sys
from pathlib import Path

OUT = Path(sys.argv[1])
OUT.mkdir(parents=True, exist_ok=True)

W, H = 800, 470
NIGHT, WHITE, BLACK = "#0A0A0A", "#FFFFFF", "#000000"
L_WHITE, L_RED, L_GREEN, L_YELLOW, L_BLUE = "#FFFFFF", "#FF2A2A", "#3DDC5C", "#FFD21F", "#2E7BFF"
RED = "#D9141E"


def f(v):
    return f"{v:.1f}".rstrip("0").rstrip(".")


def pts(points):
    return " ".join(f"{f(x)},{f(y)}" for x, y in points)


def svg(body, title, w=W, h=H):
    return ('<?xml version="1.0" encoding="UTF-8"?>\n'
            f"<!-- {title} -->\n"
            f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">\n'
            + "".join(f"  {line}\n" for line in body) + "</svg>\n")


class Style:
    def __init__(self, night):
        self.night = night
        self.bg = NIGHT if night else WHITE
        self.ink = WHITE if night else BLACK

    def line(self, width=3):
        return f'fill="none" stroke="{self.ink}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round"'

    def shape(self, width=3, fill=None):
        return f'fill="{fill or self.bg}" stroke="{self.ink}" stroke-width="{width}" stroke-linejoin="round"'


def frame(st, x=0, w=W, h=H):
    return [f'<rect x="{x + 3}" y="3" width="{w - 6}" height="{h - 6}" fill="{st.bg}" stroke="{BLACK}" stroke-width="6"/>']


BOUNDS = []


def grow(x0, y0, x1=None, y1=None):
    x1 = x0 if x1 is None else x1
    y1 = y0 if y1 is None else y1
    if not BOUNDS:
        BOUNDS.extend([x0, y0, x1, y1])
    else:
        BOUNDS[0], BOUNDS[1] = min(BOUNDS[0], x0), min(BOUNDS[1], y0)
        BOUNDS[2], BOUNDS[3] = max(BOUNDS[2], x1), max(BOUNDS[3], y1)


class Proj:
    """Oblique projection. x: stern → bow, y: port (−) → starboard (+, towards the viewer), z: up."""

    def __init__(self, ox, oy, k=1.0):
        self.ox, self.oy, self.k = ox, oy, k

    def __call__(self, x, y, z):
        k = self.k
        sx, sy = self.ox + k * (x * 56 - y * 16), self.oy + k * (x * 8 + y * 23 - z * 46)
        grow(sx, sy)
        return (sx, sy)


# ---------------------------------------------------------------- vessel parts

def poly(st, P, points, width=3, fill=None):
    return f'<polygon points="{pts([P(*p) for p in points])}" {st.shape(width, fill)}/>'


def seg(st, P, a, b, width=3):
    (x1, y1), (x2, y2) = P(*a), P(*b)
    return f'<line x1="{f(x1)}" y1="{f(y1)}" x2="{f(x2)}" y2="{f(y2)}" {st.line(width)}/>'


def pline(st, P, points, width=3):
    return f'<polyline points="{pts([P(*p) for p in points])}" {st.line(width)}/>'


class Hull:
    def __init__(self, length, beam, depth, bow_rise=0.35, kind="ship"):
        self.L, self.hb, self.D, self.rise, self.kind = length, beam / 2, depth, bow_rise, kind

    def half(self, x):
        t = x / self.L
        if self.kind == "pontoon":
            return self.hb
        if t < 0.05:
            return self.hb * (0.86 + 0.14 * t / 0.05)
        if t < 0.66:
            return self.hb
        u = (t - 0.66) / 0.34
        return self.hb * max(0.0, 1 - u ** 2.1) ** 0.6

    def deck_z(self, x):
        t = x / self.L
        if self.kind == "pontoon":
            return self.D
        return self.D + self.rise * t ** 4 + 0.08 * (1 - t) ** 6

    def draw(self, st, P, fill=None):
        n = 36
        xs = [self.L * i / n for i in range(n + 1)]
        if self.kind == "pontoon":
            L, b, D = self.L, self.hb, self.D
            return [
                poly(st, P, [(0, -b, D), (L, -b, D), (L, b, D), (0, b, D)], fill=fill),
                poly(st, P, [(0, b, D), (L, b, D), (L, b, 0), (0, b, 0)]),
                poly(st, P, [(L, -b, D), (L, b, D), (L, b, 0), (L, -b, 0)]),
            ]
        deck_s = [(x, self.half(x), self.deck_z(x)) for x in xs]
        deck_p = [(x, -self.half(x), self.deck_z(x)) for x in xs]
        wl = [(0.04 * self.L + x * 0.92, 0.9 * self.half(0.04 * self.L + x * 0.92), 0) for x in xs]
        wl[-1] = (0.96 * self.L, 0, 0)
        side = deck_s + wl[::-1]
        strake = [(x, self.half(x), self.deck_z(x) - 0.2) for x in xs[1:-2]]
        return [
            poly(st, P, deck_s + deck_p[::-1], fill=fill),
            poly(st, P, side),
            pline(st, P, strake, 2.5),
        ]

    def top(self, x, side=0.0):
        return (x, side * self.half(x), self.deck_z(x))


def box(st, P, x0, x1, y0, y1, z0, z1, fill=None, stripes=0):
    out = [
        poly(st, P, [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], fill=fill),
        poly(st, P, [(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)], fill=fill),
        poly(st, P, [(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)], fill=fill),
    ]
    for i in range(1, stripes + 1):
        z = z0 + (z1 - z0) * i / (stripes + 1)
        out.append(seg(st, P, (x0, y1, z), (x1, y1, z), 2))
    return out


def cylinder(st, P, x, r, z0, z1):
    ring = [(x + r * math.cos(a), r * math.sin(a)) for a in [i * math.pi / 12 for i in range(24)]]
    top = [P(cx, cy, z1) for cx, cy in ring]
    bottom = [P(cx, cy, z0) for cx, cy in ring]
    hull = convex_hull(top + bottom)
    return [f'<polygon points="{pts(hull)}" {st.shape()}/>', f'<polygon points="{pts(top)}" {st.shape(2.5)}/>']


def convex_hull(points):
    points = sorted(set((round(x, 2), round(y, 2)) for x, y in points))

    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])

    lower, upper = [], []
    for p in points:
        while len(lower) >= 2 and cross(lower[-2], lower[-1], p) <= 0:
            lower.pop()
        lower.append(p)
    for p in reversed(points):
        while len(upper) >= 2 and cross(upper[-2], upper[-1], p) <= 0:
            upper.pop()
        upper.append(p)
    return lower[:-1] + upper[:-1]


def screen_yard(st, P, x, z, half=56):
    """Yard drawn across the picture (like the official drawings), returns its two ends."""
    mx, my = P(x, 0, z)
    grow(mx - half - 20, my, mx + half + 20, my)
    line = f'<line x1="{f(mx - half)}" y1="{f(my)}" x2="{f(mx + half)}" y2="{f(my)}" {st.line(3)}/>'
    return line, (mx - half, my), (mx + half, my)


def mast(st, P, x, z0, z1, yard=None, y=0.0, width=4):
    out = [seg(st, P, (x, y, z0), (x, y, z1), width)]
    if yard:
        z, half = yard
        out.append(seg(st, P, (x, y - half, z), (x, y + half, z), 3))
    return out


# ---------------------------------------------------------------- lights and day signals

def lamp(xy, colour, kind="round", size=1.0):
    x, y = xy
    grow(x - 24 * size, y - 24 * size, x + 24 * size, y + 24 * size)
    if kind == "square":
        s = 26 * size
        return [
            f'<rect x="{f(x - s / 2 - 8)}" y="{f(y - s / 2 - 8)}" width="{f(s + 16)}" height="{f(s + 16)}" rx="10" fill="{colour}" fill-opacity="{0.18 if colour == L_WHITE else 0.32}"/>',
            f'<rect x="{f(x - s / 2)}" y="{f(y - s / 2)}" width="{f(s)}" height="{f(s)}" rx="3" fill="{colour}"/>',
        ]
    r = 14 * size
    return [
        f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r + 9)}" fill="{colour}" fill-opacity="{0.18 if colour == L_WHITE else 0.32}"/>',
        f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r)}" fill="{colour}"/>',
    ]


def flashing(xy, colour, r=14):
    """All-round flashing light (rays)."""
    x, y = xy
    grow(x - r - 18, y - r - 18, x + r + 18, y + r + 18)
    out = [f'<circle cx="{f(x)}" cy="{f(y)}" r="{r + 10}" fill="{colour}" fill-opacity="0.3"/>']
    for i in range(12):
        a = i * math.pi / 6
        out.append(f'<line x1="{f(x + math.cos(a) * (r + 4))}" y1="{f(y + math.sin(a) * (r + 4))}" '
                   f'x2="{f(x + math.cos(a) * (r + 17))}" y2="{f(y + math.sin(a) * (r + 17))}" stroke="{colour}" stroke-width="4" stroke-linecap="round"/>')
    out.append(f'<circle cx="{f(x)}" cy="{f(y)}" r="{r}" fill="{colour}"/>')
    return out


SHAPE_H = {"ball": 30, "diamond": 38, "cylinder": 38, "cone_up": 28, "cone_down": 28, "light": 28}


def shape(kind, cx, top, ink=BLACK):
    grow(cx - 16, top, cx + 16, top + SHAPE_H[kind])
    if kind == "ball":
        return [f'<circle cx="{f(cx)}" cy="{f(top + 15)}" r="15" fill="{ink}"/>']
    if kind == "diamond":
        return [f'<polygon points="{pts([(cx, top), (cx + 14, top + 19), (cx, top + 38), (cx - 14, top + 19)])}" fill="{ink}"/>']
    if kind == "cylinder":
        return [f'<rect x="{f(cx - 12)}" y="{f(top)}" width="24" height="38" fill="{ink}"/>']
    if kind == "cone_up":
        return [f'<polygon points="{pts([(cx, top), (cx + 16, top + 28), (cx - 16, top + 28)])}" fill="{ink}"/>']
    if kind == "cone_down":
        return [f'<polygon points="{pts([(cx - 16, top), (cx + 16, top), (cx, top + 28)])}" fill="{ink}"/>']
    raise ValueError(kind)


def hoist(st, anchor, items, gap=7, line=True):
    """Vertical row of day signals or all-round lights hanging below `anchor` (screen point).
    items: shape names or ("light", colour)."""
    x, y = anchor
    out, signals, top = [], [], y + gap
    for item in items:
        if isinstance(item, tuple):
            signals += lamp((x, top + 14), item[1])
            top += SHAPE_H["light"] + gap + 2
        else:
            signals += shape(item, x, top)
            top += SHAPE_H[item] + gap
    if line and not st.night:
        out.append(f'<line x1="{f(x)}" y1="{f(y)}" x2="{f(x)}" y2="{f(top)}" stroke="{BLACK}" stroke-width="2.5"/>')
    return out + signals


def lights(*items):
    return [("light", c) for c in items]


# ---------------------------------------------------------------- vessel types

class Vessel:
    def __init__(self):
        self.body, self.points = [], {}

    def p(self, name):
        return self.points[name]


def cargo(st, P, long_ship=True, deck_fill=None, masts=True):
    """Coaster/cargo ship, bridge aft of midships, foremast and mainmast."""
    v, h = Vessel(), Hull(10, 1.6, 0.85)
    D = h.D
    v.body += h.draw(st, P, deck_fill)
    v.body += box(st, P, 5.0, 6.6, -0.5, 0.5, h.deck_z(5.0), h.deck_z(5.0) + 0.22)
    v.body += box(st, P, 7.0, 8.0, -0.45, 0.45, h.deck_z(7.0), h.deck_z(7.0) + 0.22)
    v.body += cylinder(st, P, 1.3, 0.3, D, D + 1.75)
    v.body += box(st, P, 2.0, 3.6, -0.66, 0.66, D, D + 0.85, stripes=0)
    v.body += box(st, P, 2.4, 3.5, -0.5, 0.5, D + 0.85, D + 1.45)
    v.body += box(st, P, 9.1, 9.6, -0.3, 0.3, h.deck_z(9.1), h.deck_z(9.1) + 0.3)
    v.body += mast(st, P, 9.7, h.deck_z(9.7), h.deck_z(9.7) + 1.95, width=3)   # jackstaff
    v.body += mast(st, P, 0.25, D, D + 0.85, width=3)                          # ensign staff
    if masts:
        if long_ship:
            v.body += mast(st, P, 3.0, D + 1.45, D + 4.8, yard=(D + 4.3, 0.5))
        v.body += mast(st, P, 8.3, h.deck_z(8.3), D + 3.3, yard=(D + 2.8, 0.45))
        # stays
        v.body.append(seg(st, P, (8.3, 0, D + 3.3), (9.95, 0, h.deck_z(9.95)), 2))
        if long_ship:
            v.body.append(seg(st, P, (3.0, 0, D + 4.8), (8.3, 0, D + 3.3), 2))
    v.points.update(
        masthead_aft=P(3.0, 0, D + 4.8), masthead_fwd=P(8.3, 0, D + 3.3),
        main_top=P(3.0, 0, D + 4.3), fore_top=P(8.3, 0, D + 2.75),
        side_green=P(3.5, 0.66, D + 1.2), side_red=P(3.5, -0.66, D + 1.2),
        stern=P(0.05, 0, D + 0.45), bow_anchor=P(9.7, 0, h.deck_z(9.7) + 2.2), stern_anchor=P(0.25, 0, D + 1.1),
    )
    return v


def small_ship(st, P, mast_x=5.6, mast_h=3.0, fishing=False):
    """Vessel under 50 m: one mast, wheelhouse amidships."""
    v, h = Vessel(), Hull(8, 1.7, 0.85, bow_rise=0.4)
    D = h.D
    v.body += h.draw(st, P)
    v.body += box(st, P, 2.4, 4.4, -0.55, 0.55, D, D + 0.65)
    v.body += box(st, P, 3.4, 4.4, -0.45, 0.45, D + 0.65, D + 1.25)
    v.body += cylinder(st, P, 2.0, 0.24, D + 0.65, D + 1.5)
    if fishing:
        v.body += [seg(st, P, (0.5, -0.6, D), (0.5, -0.6, D + 1.0)), seg(st, P, (0.5, 0.6, D), (0.5, 0.6, D + 1.0)),
                   seg(st, P, (0.5, -0.6, D + 1.0), (0.5, 0.6, D + 1.0))]
    v.body += mast(st, P, mast_x, h.deck_z(mast_x), D + mast_h, yard=(D + mast_h - 0.6, 0.45))
    v.body += mast(st, P, 7.55, h.deck_z(7.55), h.deck_z(7.55) + 1.2, width=3)   # jackstaff
    v.body.append(seg(st, P, (mast_x, 0, D + mast_h), (7.9, 0, h.deck_z(7.9)), 2))
    v.body.append(seg(st, P, (mast_x, 0, D + mast_h), (0.3, 0, D + 0.1), 2))
    v.points.update(
        masthead=P(mast_x, 0, D + mast_h), top=P(mast_x, 0, D + mast_h - 0.55),
        side_green=P(4.4, 0.55, D + 1.0), side_red=P(4.4, -0.55, D + 1.0),
        stern=P(0.05, 0, D + 0.45), bow_anchor=P(7.55, 0, h.deck_z(7.55) + 1.45), stern_anchor=P(0.3, 0, D + 0.9),
    )
    return v


def tanker(st, P):
    v, h = Vessel(), Hull(12.5, 1.7, 0.8, bow_rise=0.45)
    D = h.D
    v.body += h.draw(st, P)
    # pipes and catwalk on deck
    for y in (-0.35, 0.0, 0.35):
        v.body.append(pline(st, P, [(2.4, y, D + 0.12), (10.6, y, h.deck_z(10.6) + 0.12)], 2))
    v.body += cylinder(st, P, 0.55, 0.28, D, D + 1.9)
    v.body += box(st, P, 0.9, 2.3, -0.72, 0.72, D, D + 0.95)
    v.body += box(st, P, 1.1, 2.2, -0.55, 0.55, D + 0.95, D + 1.5)
    v.body += mast(st, P, 1.7, D + 1.5, D + 5.1, yard=(D + 4.6, 0.5))
    v.body += mast(st, P, 11.2, h.deck_z(11.2), h.deck_z(11.2) + 2.2, yard=(h.deck_z(11.2) + 1.7, 0.4))
    v.points.update(
        masthead_aft=P(1.7, 0, D + 5.1), masthead_fwd=P(11.2, 0, h.deck_z(11.2) + 2.2),
        main_top=P(1.7, 0, D + 4.6), side_green=P(2.2, 0.72, D + 1.25), side_red=P(2.2, -0.72, D + 1.25),
        stern=P(0.05, 0, D + 0.45),
    )
    return v


def tug(st, P, masthead_count):
    v, h = Vessel(), Hull(4.6, 1.5, 0.75, bow_rise=0.35)
    D = h.D
    v.body += h.draw(st, P)
    v.body += box(st, P, 1.7, 3.0, -0.5, 0.5, D, D + 0.55)
    v.body += box(st, P, 2.1, 3.0, -0.42, 0.42, D + 0.55, D + 1.1)
    v.body += cylinder(st, P, 1.3, 0.22, D + 0.2, D + 1.5)
    v.body += mast(st, P, 3.4, h.deck_z(3.4), D + 4.2, yard=(D + 3.85, 0.35))
    v.body += mast(st, P, 0.35, D, D + 1.6)
    v.points.update(
        top=P(3.4, 0, D + 4.25), side_green=P(3.0, 0.5, D + 0.85), side_red=P(3.0, -0.5, D + 0.85),
        stern=P(0.35, 0, D + 0.75), towing=P(0.35, 0, D + 1.35), hook=P(0.6, 0, D + 0.3),
        masthead_count=masthead_count,
    )
    return v


def towed(st, P):
    v, h = Vessel(), Hull(5.2, 1.3, 0.7, bow_rise=0.3)
    D = h.D
    v.body += h.draw(st, P)
    v.body += box(st, P, 1.0, 2.2, -0.42, 0.42, D, D + 0.5)
    v.body += mast(st, P, 4.1, h.deck_z(4.1), h.deck_z(4.1) + 1.4)
    v.points.update(side_green=P(3.4, 0.55, D + 0.55), side_red=P(3.6, -0.55, h.deck_z(3.6) + 1.0),
                    stern=P(0.05, 0, D + 0.4), bow=P(5.1, 0, h.deck_z(5.1)))
    return v


def dredger(st, P, hopper=False):
    v = Vessel()
    if hopper:
        h = Hull(11, 1.7, 0.85, bow_rise=0.4)
        D = h.D
        v.body += h.draw(st, P)
        v.body += box(st, P, 3.6, 8.6, -0.55, 0.55, D, D + 0.45)
        for x in [4.2, 4.9, 5.6, 6.3, 7.0, 7.7]:
            v.body.append(seg(st, P, (x, 0.55, D), (x, 0.55, D + 0.45), 2))
        # suction pipe along the near side, going down into the water
        v.body.append(pline(st, P, [(7.6, 0.95, D + 0.2), (5.0, 0.95, D + 0.1), (3.2, 1.0, -0.6)], 4))
        v.body += box(st, P, 1.2, 2.8, -0.66, 0.66, D, D + 0.8)
        v.body += box(st, P, 1.5, 2.6, -0.5, 0.5, D + 0.8, D + 1.35)
        v.body += cylinder(st, P, 0.6, 0.25, D, D + 1.6)
        v.body += mast(st, P, 2.1, D + 1.35, D + 4.4, yard=(D + 4.2, 0.4))
        v.body += mast(st, P, 9.4, h.deck_z(9.4), h.deck_z(9.4) + 3.0)
        zy = h.deck_z(9.4) + 2.7
        yard, near, far = screen_yard(st, P, 9.4, zy)
        v.body.append(yard)
        v.points.update(
            rwr=P(2.1, 0, D + 4.2), masthead_aft=P(2.1, 0, D + 4.5), masthead_fwd=P(9.4, 0, h.deck_z(9.4) + 3.05),
            yard_near=near, yard_far=far,
            side_green=P(2.6, 0.66, D + 1.1), side_red=P(2.6, -0.66, D + 1.1), stern=P(0.05, 0, D + 0.45),
        )
        return v
    h = Hull(8.5, 2.0, 0.5, kind="pontoon")
    D = h.D
    v.body += h.draw(st, P)
    v.body += box(st, P, 0.6, 2.4, -0.7, 0.7, D, D + 0.7, stripes=3)
    v.body += box(st, P, 2.6, 3.6, -0.55, 0.55, D, D + 1.7)
    # bucket ladder from the tower down to the water at the bow, with buckets
    a, b = (3.6, 0.0, D + 1.6), (7.2, 0.0, -0.3)
    v.body.append(seg(st, P, (a[0], -0.25, a[2]), (b[0], -0.25, b[2]), 3))
    v.body.append(seg(st, P, (a[0], 0.25, a[2]), (b[0], 0.25, b[2]), 3))
    for i in range(1, 8):
        t = i / 8
        x, z = a[0] + (b[0] - a[0]) * t, a[2] + (b[2] - a[2]) * t
        cx, cy = P(x, 0.25, z)
        v.body.append(f'<path d="M{f(cx - 12)},{f(cy - 4)} a13,13 0 0,0 24,4" {st.line(3)}/>')
    v.body += mast(st, P, 0.9, D + 0.7, D + 3.3)
    v.body += mast(st, P, 7.6, D, D + 3.2)
    yard, near, far = screen_yard(st, P, 7.6, D + 2.7)
    v.body.append(yard)
    v.points.update(rwr=P(0.9, 0, D + 3.3), yard_near=near, yard_far=far,
                    anchor_line=P(8.4, 0.9, D))
    return v


def patrol(st, P):
    v, h = Vessel(), Hull(7, 1.6, 0.7, bow_rise=0.25)
    D = h.D
    v.body += h.draw(st, P)
    v.body.append(poly(st, P, [(2.2, -0.55, D + 0.75), (3.6, -0.5, D + 0.75), (4.6, -0.55, D), (2.2, -0.55, D)]))
    v.body += box(st, P, 2.0, 3.6, -0.55, 0.55, D, D + 0.75)
    v.body.append(poly(st, P, [(3.6, -0.55, D + 0.75), (3.6, 0.55, D + 0.75), (4.5, 0.55, D), (4.5, -0.55, D)]))
    v.body += mast(st, P, 2.9, D + 0.75, D + 2.9, yard=(D + 2.2, 0.35))
    v.points.update(blue=P(2.9, 0, D + 3.25), masthead=P(2.9, 0, D + 2.45),
                    side_green=P(3.6, 0.55, D + 0.5), side_red=P(3.6, -0.55, D + 0.5), stern=P(0.05, 0, D + 0.4))
    return v


# ---------------------------------------------------------------- composition helpers

def run_lights(v, mastheads=(), sides=True, stern=True):
    out = []
    for name in mastheads:
        out += lamp(v.p(name), L_WHITE, "square")
    if sides:
        out += lamp(v.p("side_red"), L_RED, "square", 0.9) + lamp(v.p("side_green"), L_GREEN, "square", 0.9)
    if stern:
        out += lamp(v.p("stern"), L_WHITE, "square", 0.8)
    return out


def fitted(body, margin=26, max_scale=1.7):
    """Scales and centres the drawing to fill the frame."""
    x0, y0, x1, y1 = BOUNDS
    s = min((W - 2 * margin) / (x1 - x0), (H - 2 * margin) / (y1 - y0), max_scale)
    tx = (W - (x1 - x0) * s) / 2 - x0 * s
    ty = (H - (y1 - y0) * s) / 2 - y0 * s
    return [f'<g transform="translate({f(tx)},{f(ty)}) scale({s:.3f})">'] + ["  " + b for b in body] + ["</g>"]


def scene(night, build, title, name):
    st = Style(night)
    BOUNDS.clear()
    drawing = build(st)
    body = frame(st) + fitted(drawing)
    (OUT / f"see_frage_{name}.svg").write_text(svg(body, title), encoding="utf-8")


def ship_with(kind, hoisted, at="main_top", mastheads=(), sides=False, stern=False, extra=None, P=None, **kw):
    def build(st):
        proj = P or Proj(110, 330)
        v = kind(st, proj, **kw)
        out = list(v.body)
        anchor = v.p(at)
        out += hoist(st, anchor, hoisted)
        if st.night:
            out += run_lights(v, mastheads, sides, stern)
        if extra:
            out += extra(st, v)
        return out
    return build


# ---------------------------------------------------------------- questions

def build_all():
    # 91: power-driven vessel under 50 m: one masthead light, sidelights, stern light
    def q91(st):
        v = small_ship(st, Proj(150, 330, 1.05))
        return v.body + run_lights(v, ["masthead"])
    scene(True, q91, "Maschinenfahrzeug in Fahrt unter 50 m: Topplicht, Seitenlichter, Hecklicht. Frage 91.", "091")

    # 92: power-driven vessel 50 m and more: two masthead lights (aft one higher)
    def q92(st):
        v = cargo(st, Proj(110, 335))
        return v.body + run_lights(v, ["masthead_aft", "masthead_fwd"])
    scene(True, q92, "Maschinenfahrzeug in Fahrt ab 50 m: zwei Topplichter, Seitenlichter, Hecklicht. Frage 92.", "092")

    # 93 / 94: towing vessel restricted in her ability to manoeuvre
    def towing(count, tows):
        def build(st):
            k = 0.95 if tows == 1 else 0.8
            out = []
            tow_vessels = []
            for i in range(tows):
                P = Proj(40 + i * 245 * k, 210 + i * 26 * k, k * 0.9)
                tow_vessels.append(towed(st, P))
            tg = tug(st, Proj(40 + tows * 245 * k + 10, 230 + tows * 26 * k, k * 1.05), count)
            # tow lines
            prev = None
            for t in tow_vessels:
                if prev is not None:
                    (x1, y1), (x2, y2) = prev.p("bow"), t.p("stern")
                    out.append(f'<path d="M{f(x1)},{f(y1)} Q{f((x1 + x2) / 2)},{f(max(y1, y2) + 25)} {f(x2)},{f(y2 + 8)}" {st.line(2.5)}/>')
                prev = t
            for t in tow_vessels:
                out += t.body
            out += tg.body
            (x1, y1), (x2, y2) = tow_vessels[-1].p("bow"), tg.p("hook")
            out.append(f'<path d="M{f(x1)},{f(y1)} Q{f((x1 + x2) / 2)},{f(max(y1, y2) + 30)} {f(x2)},{f(y2)}" {st.line(2.5)}/>')
            for t in tow_vessels:
                out += lamp(t.p("side_red"), L_RED, "square", 0.8) + lamp(t.p("side_green"), L_GREEN, "square", 0.8)
                out += lamp(t.p("stern"), L_WHITE, "square", 0.75)
            # tug: masthead lights in a vertical line on the near side of the mast, RAM lights on the far side
            tx, ty = tg.p("top")
            for i in range(count):
                out += lamp((tx + 16, ty + 4 + i * 34), L_WHITE, "square", 0.9)
            for i, c in enumerate([L_RED, L_WHITE, L_RED]):
                out += lamp((tx - 18, ty + 4 + i * 34), c, "round", 0.85)
            out += lamp(tg.p("side_red"), L_RED, "square", 0.8) + lamp(tg.p("side_green"), L_GREEN, "square", 0.8)
            out += lamp(tg.p("towing"), L_YELLOW, "square", 0.8) + lamp(tg.p("stern"), L_WHITE, "square", 0.8)
            return out
        return build
    scene(True, towing(2, 1), "Manövrierbehinderter Schleppverband bis 200 m: zwei Topplichter, Rot-Weiß-Rot, Schlepplicht. Frage 93.", "093")
    scene(True, towing(3, 2), "Manövrierbehinderter Schleppverband über 200 m: drei Topplichter, Rot-Weiß-Rot, Schlepplicht. Frage 94.", "094")

    # 97 / 98 / 99: not under command
    scene(True, ship_with(cargo, lights(L_RED, L_RED)), "Manövrierunfähiges Fahrzeug: zwei rote Rundumlichter. Frage 97.", "097")
    scene(True, ship_with(cargo, lights(L_RED, L_RED), sides=True, stern=True),
          "Manövrierunfähiges Fahrzeug mit Fahrt durchs Wasser: zwei rote Rundumlichter, Seitenlichter, Hecklicht. Frage 98.", "098")
    scene(False, ship_with(cargo, ["ball", "ball"]), "Manövrierunfähiges Fahrzeug: zwei schwarze Bälle. Frage 99.", "099")

    # 102 / 103 / 104: restricted in her ability to manoeuvre
    scene(True, ship_with(cargo, lights(L_RED, L_WHITE, L_RED)), "Manövrierbehindertes Fahrzeug: Rot-Weiß-Rot. Frage 102.", "102")
    scene(True, ship_with(cargo, lights(L_RED, L_WHITE, L_RED), mastheads=["masthead_aft", "masthead_fwd"], sides=True, stern=True),
          "Manövrierbehindertes Fahrzeug mit Fahrt ab 50 m: Rot-Weiß-Rot, zwei Topplichter, Seitenlichter, Hecklicht. Frage 103.", "103")
    scene(False, ship_with(cargo, ["ball", "diamond", "ball"]), "Manövrierbehindertes Fahrzeug: Ball, Rhombus, Ball. Frage 104.", "104")

    # 105 / 106 / 107: aground
    def aground(long_ship):
        def build(st):
            if long_ship:
                v = cargo(st, Proj(110, 335))
                out = v.body + hoist(st, v.p("main_top"), lights(L_RED, L_RED))
                return out + lamp(v.p("bow_anchor"), L_WHITE) + lamp(v.p("stern_anchor"), L_WHITE)
            v = small_ship(st, Proj(150, 330, 1.05))
            return v.body + hoist(st, v.p("top"), lights(L_RED, L_RED)) + lamp(v.p("bow_anchor"), L_WHITE)
        return build
    scene(True, aground(False), "Grundsitzer unter 50 m: Ankerlicht und zwei rote Rundumlichter. Frage 105.", "105")
    scene(False, ship_with(cargo, ["ball", "ball", "ball"]), "Grundsitzer: drei schwarze Bälle. Frage 106.", "106")
    scene(True, aground(True), "Grundsitzer ab 50 m: zwei Ankerlichter und zwei rote Rundumlichter. Frage 107.", "107")

    # 108 / 109: constrained by her draught
    tanker_p = Proj(70, 345, 0.98)
    scene(True, ship_with(tanker, lights(L_RED, L_RED, L_RED), mastheads=["masthead_aft", "masthead_fwd"], sides=True, stern=True, P=tanker_p),
          "Tiefgangbehindertes Fahrzeug ab 50 m: drei rote Rundumlichter, zwei Topplichter, Seitenlichter, Hecklicht. Frage 108.", "108")
    scene(False, ship_with(tanker, ["cylinder"], P=tanker_p), "Tiefgangbehindertes Fahrzeug: schwarzer Zylinder. Frage 109.", "109")

    # 110: trawler 50 m and more making way: green over white, masthead light aft and higher, sidelights, stern light
    def q110(st):
        P = Proj(120, 335, 1.0)
        v = small_ship(st, P, mast_x=5.9, mast_h=2.6, fishing=True)
        out = list(v.body)
        out += mast(st, P, 1.6, 0.85, 0.85 + 3.6)
        out.append(seg(st, P, (0.5, 0, 0.85 + 1.0), (-1.4, 0, -0.2), 2))   # trawl warps
        out.append(seg(st, P, (0.5, 0.4, 0.85 + 1.0), (-1.4, 0.6, -0.2), 2))
        out += hoist(st, v.p("top"), lights(L_GREEN, L_WHITE))
        out += lamp(P(1.6, 0, 0.85 + 3.6), L_WHITE, "square")
        out += run_lights(v, [])
        return out
    scene(True, q110, "Trawler ab 50 m mit Fahrt durchs Wasser: Grün über Weiß, Topplicht achtern höher, Seitenlichter, Hecklicht. Frage 110.", "110")

    # 111: fishing vessel not trawling, no way: red over white
    def q111(st):
        P = Proj(120, 320, 1.0)
        v = small_ship(st, P, mast_x=5.6, mast_h=2.9, fishing=True)
        out = list(v.body)
        out.append(f'<path d="M{pts([P(7.2, 0.5, 1.0)])} Q{pts([P(9.5, 1.2, 0.3)])} {pts([P(12.2, 1.4, -0.3)])}" {st.line(2.5)}/>')
        out += hoist(st, v.p("top"), lights(L_RED, L_WHITE))
        return out
    scene(True, q111, "Fischendes Fahrzeug, das nicht trawlt: Rot über Weiß. Frage 111.", "111")

    # 112: fishing vessel by day: two cones with points together
    scene(False, ship_with(small_ship, ["cone_down", "cone_up"], at="top", P=Proj(150, 330, 1.05), mast_x=5.6, mast_h=3.0, fishing=True),
          "Fischendes Fahrzeug: zwei Kegel mit den Spitzen zueinander. Frage 112.", "112")

    # 115: at anchor, 100 m and more: two anchor lights and deck lights
    def q115(st):
        v = cargo(st, Proj(110, 335), deck_fill="#8C8C8C")
        out = list(v.body)
        out += lamp(v.p("bow_anchor"), L_WHITE) + lamp(v.p("stern_anchor"), L_WHITE)
        # anchor chain
        (x, y) = Proj(110, 335)(9.95, 0.1, 1.0)
        out.append(f'<path d="M{f(x)},{f(y)} q18,30 40,58" fill="none" stroke="{st.ink}" stroke-width="3" stroke-dasharray="6 5"/>')
        return out
    scene(True, q115, "Ankerlieger ab 100 m: zwei Ankerlichter, Deck beleuchtet. Frage 115.", "115")

    # 133 / 134: constrained by her draught (behaviour)
    scene(False, ship_with(tanker, ["cylinder"], P=tanker_p), "Tiefgangbehindertes Fahrzeug: schwarzer Zylinder. Frage 133.", "133")
    scene(True, ship_with(tanker, lights(L_RED, L_RED, L_RED), mastheads=["masthead_aft", "masthead_fwd"], sides=True, stern=True, P=tanker_p),
          "Tiefgangbehindertes Fahrzeug: drei rote Rundumlichter. Frage 134.", "134")

    # 148 / 149 / 150: dredging
    def dredging(night, mode):
        def build(st):
            hopper = mode == "with_way"
            P = Proj(130, 330, 0.95) if hopper else Proj(140, 320, 1.0)
            v = dredger(st, P, hopper=hopper)
            out = list(v.body)
            if night:
                out += hoist(st, v.p("rwr"), lights(L_RED, L_WHITE, L_RED))
                if hopper:
                    out += hoist(st, v.p("yard_near"), lights(L_GREEN, L_GREEN), line=False)
                    out += hoist(st, v.p("yard_far"), lights(L_GREEN, L_GREEN), line=False)
                    out += run_lights(v, ["masthead_aft", "masthead_fwd"])
                else:
                    out += hoist(st, v.p("yard_near"), lights(L_GREEN, L_GREEN), line=False)
                    out += hoist(st, v.p("yard_far"), lights(L_RED, L_RED), line=False)
            else:
                out += hoist(st, v.p("rwr"), ["ball", "diamond", "ball"])
                out += hoist(st, v.p("yard_near"), ["diamond", "diamond"])
                out += hoist(st, v.p("yard_far"), ["ball", "ball"])
            return out
        return build
    scene(False, dredging(False, "day"), "Baggerndes Fahrzeug, das die Schifffahrt behindert: Ball-Rhombus-Ball, zwei Rhomben (Passierseite), zwei Bälle. Frage 148.", "148")
    scene(True, dredging(True, "with_way"), "Baggerndes Fahrzeug mit Fahrt durchs Wasser: Rot-Weiß-Rot, Topplichter, Seitenlichter, je zwei grüne Rundumlichter. Frage 149.", "149")
    scene(True, dredging(True, "no_way"), "Baggerndes Fahrzeug ohne Fahrt: Rot-Weiß-Rot, zwei grüne (Passierseite) und zwei rote Rundumlichter. Frage 150.", "150")

    # 151: dangerous goods: red flag by day, red all-round light at night (two halves)
    def q151(st_unused):
        day, night = Style(False), Style(True)
        out = [f'<rect x="3" y="3" width="794" height="464" fill="{WHITE}" stroke="{BLACK}" stroke-width="6"/>',
               f'<rect x="400" y="6" width="394" height="458" fill="{NIGHT}"/>']
        Pd, Pn = Proj(30, 350, 0.72), Proj(424, 350, 0.72)
        vd, vn = small_ship(day, Pd), small_ship(night, Pn)
        out += vd.body + vn.body
        mx, my = vd.p("masthead")
        out.append(f'<polygon points="{pts([(mx, my - 2), (mx + 64, my - 2), (mx + 46, my + 18), (mx + 64, my + 38), (mx, my + 38)])}" fill="{RED}" stroke="{BLACK}" stroke-width="2.5" stroke-linejoin="round"/>')
        out += lamp(vn.p("masthead"), L_RED)
        out += lamp(vn.p("side_red"), L_RED, "square", 0.7) + lamp(vn.p("side_green"), L_GREEN, "square", 0.7)
        out.append(f'<line x1="400" y1="6" x2="400" y2="464" stroke="{BLACK}" stroke-width="4"/>')
        return out
    (OUT / "see_frage_151.svg").write_text(svg(q151(None), "Fahrzeug mit gefährlichen Gütern: am Tag rote Flagge (B), nachts rotes Rundumlicht. Frage 151."), encoding="utf-8")

    # 154: vessel of a public authority: blue flashing light
    def q154(st):
        v = patrol(st, Proj(130, 340, 1.15))
        out = list(v.body)
        out += flashing(v.p("blue"), L_BLUE)
        out += run_lights(v, ["masthead"])
        return out
    scene(True, q154, "Fahrzeug des öffentlichen Dienstes im Einsatz: blaues Funkellicht. Frage 154.", "154")


build_all()
print("ok")
