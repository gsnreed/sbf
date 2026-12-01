"""SVGs for the signs, buoys, flags, sound and light signals and weather charts of the See catalogue.

Text (numbers, "oder", "Wiederkehr", "Sperrgebiet") is converted to paths with fontTools (DejaVu Sans),
so the files contain no <text>. Only rect, circle, ellipse, polygon, line and path elements with
solid colours are used.
"""
import math
import os
import sys
from pathlib import Path

from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
from fontTools.ttLib import TTFont

OUT = Path(sys.argv[1])
OUT.mkdir(parents=True, exist_ok=True)

INK, WHITE, NIGHT = "#141414", "#FFFFFF", "#0A0A0A"
RED, GREEN, YELLOW, BLUE, GREY = "#E3102D", "#3FA650", "#F6D90F", "#1F6FD1", "#8A8A8A"
L_RED, L_GREEN, L_WHITE = "#FF2A2A", "#3DDC5C", "#FFFFFF"
FONT_DIR = Path(os.environ.get("DEJAVU_DIR", "/usr/share/fonts/truetype/dejavu"))
BOLD = TTFont(str(FONT_DIR / "DejaVuSans-Bold.ttf"))
REGULAR = TTFont(str(FONT_DIR / "DejaVuSans.ttf"))


def f(v):
    return f"{v:.1f}".rstrip("0").rstrip(".")


def pts(points):
    return " ".join(f"{f(x)},{f(y)}" for x, y in points)


def svg(w, h, body, title):
    return ('<?xml version="1.0" encoding="UTF-8"?>\n'
            f"<!-- {title} -->\n"
            f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">\n'
            + "".join(f"  {line}\n" for line in body) + "</svg>\n")


def write(name, w, h, body, title):
    (OUT / f"see_frage_{name}.svg").write_text(svg(w, h, body, title), encoding="utf-8")


def background(w, h, colour=WHITE):
    return [f'<rect x="0" y="0" width="{w}" height="{h}" fill="{colour}"/>']


def text(s, x, y, size, fill=INK, anchor="start", font=BOLD):
    """Text as a path; (x, y) is the baseline start (or middle/end)."""
    glyphs, cmap = font.getGlyphSet(), font.getBestCmap()
    scale = size / font["head"].unitsPerEm
    names = [cmap[ord(c)] for c in s]
    width = sum(font["hmtx"][n][0] for n in names) * scale
    if anchor == "middle":
        x -= width / 2
    elif anchor == "end":
        x -= width
    pen = SVGPathPen(glyphs, ntos=lambda v: f(v))
    for n in names:
        glyphs[n].draw(TransformPen(pen, (scale, 0, 0, -scale, x, y)))
        x += font["hmtx"][n][0] * scale
    return f'<path d="{pen.getCommands()}" fill="{fill}"/>'


# ---------------------------------------------------------------- polygon helpers (bands)

def clip_slab(poly, y0, y1):
    """Clips a convex polygon to the horizontal slab y0 <= y <= y1 (Sutherland–Hodgman)."""
    def clip(points, keep, cut):
        out = []
        for i, p in enumerate(points):
            q = points[(i + 1) % len(points)]
            if keep(p):
                out.append(p)
                if not keep(q):
                    out.append(cut(p, q))
            elif keep(q):
                out.append(cut(p, q))
        return out

    def cut_at(yc):
        return lambda p, q: (p[0] + (q[0] - p[0]) * (yc - p[1]) / (q[1] - p[1]), yc)

    poly = clip(poly, lambda p: p[1] >= y0, cut_at(y0))
    if poly:
        poly = clip(poly, lambda p: p[1] <= y1, cut_at(y1))
    return poly


def banded(polys, bands, outline=INK, width=2.5):
    """Fills convex polygons with horizontal colour bands: bands = [(y_top, y_bottom, colour), ...]."""
    out = []
    for poly in polys:
        for y0, y1, colour in bands:
            part = clip_slab(poly, y0, y1)
            if len(part) >= 3:
                out.append(f'<polygon points="{pts(part)}" fill="{colour}"/>')
    for poly in polys:
        out.append(f'<polygon points="{pts(poly)}" fill="none" stroke="{outline}" stroke-width="{width}" stroke-linejoin="round"/>')
    return out


def bar(x0, y0, x1, y1, w):
    """Thin quad along a line (for lattice members)."""
    dx, dy = x1 - x0, y1 - y0
    n = math.hypot(dx, dy)
    ox, oy = -dy / n * w / 2, dx / n * w / 2
    return [(x0 + ox, y0 + oy), (x1 + ox, y1 + oy), (x1 - ox, y1 - oy), (x0 - ox, y0 - oy)]


def ground(x0, x1, y):
    return f'<line x1="{f(x0)}" y1="{f(y)}" x2="{f(x1)}" y2="{f(y)}" stroke="{INK}" stroke-width="3"/>'


# ---------------------------------------------------------------- buoy bodies (front view, base on y = g)

def lighted_buoy(cx, g, s=1.0):
    """Lighted buoy: wide base, lattice tower, lantern platform. Returns (polygons, top y)."""
    base = [(cx - 72 * s, g), (cx - 72 * s, g - 34 * s), (cx - 56 * s, g - 50 * s), (cx + 56 * s, g - 50 * s), (cx + 72 * s, g - 34 * s), (cx + 72 * s, g)]
    ring = [(cx - 30 * s, g - 50 * s), (cx + 30 * s, g - 50 * s), (cx + 30 * s, g - 62 * s), (cx - 30 * s, g - 62 * s)]
    top_y = g - 215 * s
    legs = [bar(cx - 26 * s, g - 62 * s, cx - 19 * s, top_y + 8 * s, 8 * s), bar(cx + 26 * s, g - 62 * s, cx + 19 * s, top_y + 8 * s, 8 * s)]
    braces = []
    levels = [g - 62 * s - i * (g - 62 * s - top_y - 8 * s) / 4 for i in range(5)]
    for a, b in zip(levels, levels[1:]):
        wa = 26 * s - 7 * s * (g - 62 * s - a) / (g - 62 * s - top_y)
        wb = 26 * s - 7 * s * (g - 62 * s - b) / (g - 62 * s - top_y)
        braces += [bar(cx - wa, a, cx + wb, b, 4 * s), bar(cx + wa, a, cx - wb, b, 4 * s)]
    platform = [(cx - 28 * s, top_y), (cx + 28 * s, top_y), (cx + 28 * s, top_y + 9 * s), (cx - 28 * s, top_y + 9 * s)]
    return [base, ring] + legs + braces + [platform], top_y


def spar(cx, g, s=1.0, h=215):
    top = g - h * s
    return [[(cx - 10 * s, g), (cx - 10 * s, top), (cx + 10 * s, top), (cx + 10 * s, g)]], top


def pillar(cx, g, s=1.0):
    base = [(cx - 34 * s, g), (cx - 34 * s, g - 40 * s), (cx + 34 * s, g - 40 * s), (cx + 34 * s, g)]
    top = g - 200 * s
    post = [(cx - 12 * s, g - 40 * s), (cx - 12 * s, top), (cx + 12 * s, top), (cx + 12 * s, g - 40 * s)]
    return [base, post], top


def cone_pillar(cx, g, s=1.0):
    """Conical base with a post (Bakentonne)."""
    base = [(cx - 32 * s, g), (cx - 10 * s, g - 95 * s), (cx + 10 * s, g - 95 * s), (cx + 32 * s, g)]
    top = g - 200 * s
    post = [(cx - 10 * s, g - 95 * s), (cx - 10 * s, top), (cx + 10 * s, top), (cx + 10 * s, g - 95 * s)]
    return [base, post], top


def arch_points(cx, g, w, h, n=16):
    """Pointed (gothic) arch of half width w and height h: two circular arcs, as a convex polygon."""
    k = (h * h - w * w) / (2 * w)
    r = w + k
    top = math.acos(k / r)
    left = [(cx + k - r * math.cos(top * i / n), g - r * math.sin(top * i / n)) for i in range(n + 1)]
    right = [(2 * cx - x, y) for x, y in reversed(left)]
    return left + right[1:]


def bishop(cx, g, s=1.0):
    """Pointed spar buoy with open ribs (2nd type of the cardinal and isolated danger marks)."""
    outer = arch_points(cx, g, 50 * s, 210 * s)
    return [outer], g - 210 * s


def bishop_ribs(cx, g, s, colour_at):
    """Inner ribs of the pointed buoy, drawn as background-coloured slits."""
    out = []
    for dx, height in ((-20, 70), (0, 115), (20, 70)):
        x = cx + dx * s
        top = g - height * s
        out.append(f'<path d="M{f(x - 6 * s)},{f(g)} L{f(x - 6 * s)},{f(top + 20 * s)} Q{f(x)},{f(top)} {f(x + 6 * s)},{f(top + 20 * s)} L{f(x + 6 * s)},{f(g)} Z" fill="{WHITE}" stroke="{INK}" stroke-width="2"/>')
    return out


def conical(cx, g, s=1.0):
    """Spitztonne (green, starboard)."""
    return [arch_points(cx, g, 48 * s, 115 * s)], g - 115 * s


def can(cx, g, s=1.0):
    """Stumpftonne (red, port): can with rounded top."""
    w, h, r = 36 * s, 62 * s, 12 * s
    points = [(cx - w, g), (cx - w, g - h + r), (cx - w + r * 0.3, g - h + r * 0.3), (cx - w + r, g - h),
              (cx + w - r, g - h), (cx + w - r * 0.3, g - h + r * 0.3), (cx + w, g - h + r), (cx + w, g)]
    return [points], g - h


def barrel(x, g, s=1.0, fill=YELLOW):
    """Lying barrel buoy (Fass) half in the water, end cap towards the viewer on the left."""
    p = lambda dx, dy: (x + dx * s, g + dy * s)
    body = (f'<path d="M{pts([p(-6, 0)])} C{pts([p(-6, -40), p(20, -78), p(70, -96)])} L{pts([p(118, -112)])} '
            f'C{pts([p(160, -124), p(170, -70), p(140, -46)])} L{pts([p(110, 0)])} Z" fill="{fill}" stroke="{INK}" stroke-width="2.5" stroke-linejoin="round"/>')
    cap = f'<path d="M{pts([p(-6, 0)])} C{pts([p(-4, -50), p(60, -62), p(92, 0)])}" fill="none" stroke="{INK}" stroke-width="2.5"/>'
    return [body, cap]


# ---------------------------------------------------------------- topmarks

def cone(cx, y, up=True, colour=INK, s=1.0):
    w, h = 22 * s, 30 * s
    if up:
        return f'<polygon points="{pts([(cx, y), (cx + w, y + h), (cx - w, y + h)])}" fill="{colour}" stroke="{INK}" stroke-width="2"/>'
    return f'<polygon points="{pts([(cx - w, y), (cx + w, y), (cx, y + h)])}" fill="{colour}" stroke="{INK}" stroke-width="2"/>'


def topmark(kind, cx, top, colour, s=1.0, optional=False, stalk=True):
    """Topmark above a buoy whose top is at `top`. Returns elements."""
    out = []
    stalk_h = 18 * s
    if stalk:
        out.append(f'<line x1="{f(cx)}" y1="{f(top)}" x2="{f(cx)}" y2="{f(top - stalk_h)}" stroke="{INK}" stroke-width="{f(3 * s)}"/>')
    y = top - stalk_h
    if kind == "cone_up":
        out.append(cone(cx, y - 34 * s, True, colour, s * 1.15))
        mid, half = y - 17 * s, 40 * s
    elif kind == "ball":
        out.append(f'<circle cx="{f(cx)}" cy="{f(y - 18 * s)}" r="{f(18 * s)}" fill="{colour}" stroke="{INK}" stroke-width="2"/>')
        mid, half = y - 18 * s, 36 * s
    elif kind == "cylinder":
        out.append(f'<rect x="{f(cx - 16 * s)}" y="{f(y - 34 * s)}" width="{f(32 * s)}" height="{f(34 * s)}" fill="{colour}" stroke="{INK}" stroke-width="2"/>')
        mid, half = y - 17 * s, 36 * s
    elif kind == "cross":
        out += [f'<polygon points="{pts(bar(cx - 18 * s, y - 36 * s, cx + 18 * s, y, 11 * s))}" fill="{colour}" stroke="{INK}" stroke-width="2"/>',
                f'<polygon points="{pts(bar(cx + 18 * s, y - 36 * s, cx - 18 * s, y, 11 * s))}" fill="{colour}" stroke="{INK}" stroke-width="2"/>']
        mid, half = y - 18 * s, 38 * s
    elif kind == "balls":
        out += [f'<circle cx="{f(cx)}" cy="{f(y - 16 * s)}" r="{f(16 * s)}" fill="{INK}"/>',
                f'<line x1="{f(cx)}" y1="{f(y - 32 * s)}" x2="{f(cx)}" y2="{f(y - 42 * s)}" stroke="{INK}" stroke-width="{f(3 * s)}"/>',
                f'<circle cx="{f(cx)}" cy="{f(y - 58 * s)}" r="{f(16 * s)}" fill="{INK}"/>']
        mid, half = y - 37 * s, 50 * s
    elif kind in ("N", "E", "S", "W"):
        lower_up, upper_up = {"N": (True, True), "E": (False, True), "S": (False, False), "W": (True, False)}[kind]
        out.append(cone(cx, y - 30 * s, lower_up, INK, s))
        out.append(cone(cx, y - 66 * s, upper_up, INK, s))
        mid, half = y - 33 * s, 48 * s
    else:
        raise ValueError(kind)
    if optional:
        size = 64 * s
        out.append(text("(", cx - half - 8 * s, mid + size * 0.36, size, INK, "end", REGULAR))
        out.append(text(")", cx + half + 8 * s, mid + size * 0.36, size, INK, "start", REGULAR))
    return out


# ---------------------------------------------------------------- withies (Pricken)

def withy(cx, g, down, h=230):
    """Pole with a broom: down=True twigs pointing down (starboard), False twigs up (port)."""
    top = g - h
    out = [f'<rect x="{f(cx - 5)}" y="{f(top + 10)}" width="10" height="{f(h - 10)}" fill="{WHITE}" stroke="{INK}" stroke-width="2.5"/>']
    twigs = []
    if down:
        tie = top + 6
        for i in range(-9, 10):
            ex = cx + i * 5.2
            ey = tie + 56 + (i % 3) * 5
            twigs.append(f'<line x1="{f(cx + i * 0.8)}" y1="{f(tie)}" x2="{f(ex)}" y2="{f(ey)}" stroke="{INK}" stroke-width="3" stroke-linecap="round"/>')
        out += [f'<polygon points="{pts([(cx - 10, tie + 4), (cx + 10, tie + 4), (cx + 40, tie + 50), (cx - 40, tie + 50)])}" fill="{INK}"/>'] + twigs
        out.append(f'<rect x="{f(cx - 9)}" y="{f(tie - 4)}" width="18" height="9" rx="2" fill="{INK}"/>')
    else:
        tie = top + 64
        for i in range(-8, 9):
            ex = cx + i * 4.6
            ey = top - (i % 3) * 5
            twigs.append(f'<line x1="{f(cx + i * 0.7)}" y1="{f(tie)}" x2="{f(ex)}" y2="{f(ey)}" stroke="{INK}" stroke-width="3" stroke-linecap="round"/>')
        out += [f'<polygon points="{pts([(cx - 9, tie), (cx + 9, tie), (cx + 30, top + 10), (cx - 30, top + 10)])}" fill="{INK}"/>'] + twigs
        out.append(f'<rect x="{f(cx - 9)}" y="{f(tie - 4)}" width="18" height="9" rx="2" fill="{WHITE}" stroke="{INK}" stroke-width="2"/>')
    return out


def tree(cx, g, h=260):
    """Small bare tree used as a withy (port side)."""
    top = g - h
    out = [f'<polygon points="{pts([(cx - 7, g), (cx - 3, top + 20), (cx + 3, top + 20), (cx + 7, g)])}" fill="{INK}"/>']
    branches = [((0, 0.55), (-48, 0.42)), ((0, 0.5), (44, 0.36)), ((0, 0.35), (-40, 0.2)), ((0, 0.32), (38, 0.16)),
                ((0, 0.2), (-22, 0.04)), ((0, 0.18), (24, 0.03)), ((-30, 0.47), (-58, 0.5)), ((26, 0.41), (52, 0.46)),
                ((-24, 0.27), (-50, 0.3)), ((22, 0.22), (44, 0.26)), ((-36, 0.45), (-42, 0.36)), ((34, 0.4), (40, 0.3))]
    for (x0, t0), (x1, t1) in branches:
        out.append(f'<line x1="{f(cx + x0)}" y1="{f(top + h * t0)}" x2="{f(cx + x1)}" y2="{f(top + h * t1)}" stroke="{INK}" stroke-width="4" stroke-linecap="round"/>')
    return out


# ---------------------------------------------------------------- signal masts

def signal_mast(x, y, w, h, night, signals):
    """Panel with a signal mast (cross) and signals hanging from the right end of the yard."""
    bg, ink = (NIGHT, L_WHITE) if night else (WHITE, INK)
    out = [f'<rect x="{f(x)}" y="{f(y)}" width="{f(w)}" height="{f(h)}" fill="{bg}" stroke="{INK}" stroke-width="4"/>']
    mx, yard_y, yard_r = x + w * 0.38, y + h * 0.2, x + w * 0.85
    out.append(f'<rect x="{f(mx - 5)}" y="{f(y + h * 0.08)}" width="10" height="{f(h * 0.84)}" fill="{ink}"/>')
    out.append(f'<rect x="{f(x + w * 0.12)}" y="{f(yard_y - 5)}" width="{f(yard_r - x - w * 0.12)}" height="10" fill="{ink}"/>')
    hx = yard_r - 16
    cy = yard_y + 5
    line_end = cy
    items = []
    for sig in signals:
        if sig in ("ball", "light_red", "light_green", "light_white"):
            items.append((sig, 52))
        else:
            items.append((sig, 56))
    total = sum(hh for _, hh in items) + 12 * len(items)
    out.append(f'<line x1="{f(hx)}" y1="{f(cy)}" x2="{f(hx)}" y2="{f(cy + 14 + total)}" stroke="{ink}" stroke-width="3"/>')
    cy += 14
    for sig, hh in items:
        if sig == "ball":
            out.append(f'<circle cx="{f(hx)}" cy="{f(cy + 26)}" r="26" fill="{INK}"/>')
        elif sig.startswith("light_"):
            colour = {"light_red": L_RED, "light_green": L_GREEN, "light_white": L_WHITE}[sig]
            out.append(f'<circle cx="{f(hx)}" cy="{f(cy + 26)}" r="36" fill="{colour}" fill-opacity="0.25"/>')
            out.append(f'<circle cx="{f(hx)}" cy="{f(cy + 26)}" r="26" fill="{colour}"/>')
        elif sig == "cone_down":
            out.append(f'<polygon points="{pts([(hx - 28, cy), (hx + 28, cy), (hx, cy + hh)])}" fill="{INK}"/>')
        elif sig == "cone_up":
            out.append(f'<polygon points="{pts([(hx, cy), (hx + 28, cy + hh), (hx - 28, cy + hh)])}" fill="{INK}"/>')
        elif sig == "cylinder":
            out.append(f'<rect x="{f(hx - 20)}" y="{f(cy)}" width="40" height="{f(hh * 1.6)}" fill="{RED}" stroke="{INK}" stroke-width="2.5"/>')
            cy += hh * 0.6
        cy += hh + 12
    return out


# ---------------------------------------------------------------- questions

def q122_123():
    def bell(cx, cy, s=1.0):
        p = lambda dx, dy: f"{f(cx + dx * s)},{f(cy + dy * s)}"
        return [
            f'<path d="M{p(-58, 60)} C{p(-40, 40)} {p(-40, -10)} {p(-30, -40)} C{p(-20, -70)} {p(20, -70)} {p(30, -40)} '
            f'C{p(40, -10)} {p(40, 40)} {p(58, 60)} Z" fill="{INK}"/>',
            f'<circle cx="{f(cx)}" cy="{f(cy - 66 * s)}" r="{f(10 * s)}" fill="none" stroke="{INK}" stroke-width="{f(5 * s)}"/>',
            f'<circle cx="{f(cx + 4 * s)}" cy="{f(cy + 70 * s)}" r="{f(13 * s)}" fill="{INK}"/>',
        ] + waves(cx + 72 * s, cy, s)

    def waves(x, y, s):
        out = []
        for i, r in enumerate((26, 46, 66)):
            out.append(f'<path d="M{f(x + (r - 20) * s * 0.3)},{f(y - r * s * 0.8)} Q{f(x + r * s * 0.9)},{f(y)} {f(x + (r - 20) * s * 0.3)},{f(y + r * s * 0.8)}" '
                       f'fill="none" stroke="{INK}" stroke-width="{f(5 * s)}" stroke-linecap="round" stroke-dasharray="{f(9 * s)} {f(7 * s)}"/>')
        return out

    def gong(cx, cy, s=1.0):
        return [
            f'<line x1="{f(cx - 52 * s)}" y1="{f(cy - 96 * s)}" x2="{f(cx + 52 * s)}" y2="{f(cy - 96 * s)}" stroke="{INK}" stroke-width="{f(5 * s)}"/>',
            f'<line x1="{f(cx - 30 * s)}" y1="{f(cy - 96 * s)}" x2="{f(cx - 22 * s)}" y2="{f(cy - 62 * s)}" stroke="{INK}" stroke-width="{f(4 * s)}"/>',
            f'<line x1="{f(cx + 30 * s)}" y1="{f(cy - 96 * s)}" x2="{f(cx + 22 * s)}" y2="{f(cy - 62 * s)}" stroke="{INK}" stroke-width="{f(4 * s)}"/>',
            f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(64 * s)}" fill="{WHITE}" stroke="{INK}" stroke-width="{f(9 * s)}"/>',
            f'<circle cx="{f(cx)}" cy="{f(cy)}" r="{f(34 * s)}" fill="none" stroke="{INK}" stroke-width="{f(4 * s)}" stroke-dasharray="{f(12 * s)} {f(9 * s)}"/>',
            f'<line x1="{f(cx + 40 * s)}" y1="{f(cy + 70 * s)}" x2="{f(cx + 112 * s)}" y2="{f(cy + 112 * s)}" stroke="{INK}" stroke-width="{f(6 * s)}" stroke-linecap="round"/>',
            f'<circle cx="{f(cx + 122 * s)}" cy="{f(cy + 118 * s)}" r="{f(22 * s)}" fill="{INK}"/>',
        ] + waves(cx + 78 * s, cy - 8 * s, s)

    body = background(480, 400) + [text("5 s", 205, 92, 72, anchor="middle")] + bell(190, 250, 1.35)
    write("122", 480, 400, body, "Glocke: etwa 5 Sekunden rasches Läuten jede Minute. Frage 122.")
    body = background(800, 400) + [text("5 s", 190, 92, 72, anchor="middle"), text("5 s", 560, 92, 72, anchor="middle")]
    body += bell(175, 250, 1.35) + gong(530, 240, 1.0)
    write("123", 800, 400, body, "Glocke und Gong: je etwa 5 Sekunden, jede Minute. Frage 123.")


def q176():
    body = background(400, 400) + [
        f'<rect x="20" y="20" width="360" height="360" fill="{RED}"/>',
        f'<rect x="76" y="76" width="248" height="248" fill="{WHITE}"/>',
        text("12", 200, 256, 150, INK, "middle"),
    ]
    write("176", 400, 400, body, "Tafelzeichen: Höchstgeschwindigkeit 12 km/h (Nord-Ostsee-Kanal). Frage 176.")


def q177():
    body = background(800, 520)
    body += signal_mast(40, 30, 330, 460, False, ["cylinder"])
    body += signal_mast(430, 30, 330, 460, True, ["light_white", "light_red", "light_white"])
    write("177", 800, 520, body, "Schutzbedürftige Anlage: am Tag roter Zylinder, nachts Weiß-Rot-Weiß. Frage 177.")


def q179():
    body = background(480, 500) + [
        f'<rect x="222" y="200" width="36" height="290" fill="{WHITE}" stroke="{INK}" stroke-width="3"/>',
        f'<polygon points="{pts(bar(80, 60, 400, 360, 58))}" fill="{YELLOW}" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>',
        f'<polygon points="{pts(bar(400, 60, 80, 360, 58))}" fill="{YELLOW}" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>',
    ]
    write("179", 480, 500, body, "Sichtzeichen: gelbes Andreaskreuz. Frage 179.")


def q180():
    # lying barrel (white) with a yellow cross band
    w, h = 640, 420
    body = background(w, h)
    body += barrel(150, 360, 2.6, WHITE)
    s, x, g = 2.6, 150, 360
    p = lambda dx, dy: f"{f(x + dx * s)},{f(g + dy * s)}"
    body += [
        f'<path d="M{p(44, 0)} L{p(44, -55)} L{p(60, -60)} L{p(60, 0)} Z" fill="{YELLOW}" stroke="{INK}" stroke-width="2"/>',
        f'<path d="M{p(40, -62)} C{p(70, -80)} {p(110, -100)} {p(130, -116)} L{p(136, -106)} C{p(116, -92)} {p(76, -70)} {p(46, -52)} Z" fill="{YELLOW}" stroke="{INK}" stroke-width="2"/>',
        f'<path d="M{p(66, -96)} C{p(100, -84)} {p(130, -66)} {p(140, -46)} L{p(130, -42)} C{p(120, -60)} {p(94, -76)} {p(62, -86)} Z" fill="{YELLOW}" stroke="{INK}" stroke-width="2"/>',
        ground(40, 600, g),
    ]
    write("180", w, h, body, "Gelbes Kreuz auf weißem Fass: gesperrt für Maschinenfahrzeuge und Wassermotorräder wegen Badebetrieb. Frage 180.")


def water_lines(x0, x1, y):
    return [f'<line x1="{f(x0)}" y1="{f(y + i * 14)}" x2="{f(x1 - i * 30)}" y2="{f(y + i * 14)}" stroke="{INK}" stroke-width="2.5" stroke-dasharray="40 14"/>' for i in range(3)]


def q182():
    w, h = 760, 460
    g = 410
    body = background(w, h)
    body += barrel(70, g, 1.55)
    body += water_lines(30, 330, g + 6)
    body += topmark("cross", 175, 150, YELLOW, 1.15, optional=True, stalk=False)
    polys, top = lighted_buoy(560, g, 1.25)
    body += banded(polys, [(0, h, YELLOW)])
    body += topmark("cross", 560, top, YELLOW, 1.15, optional=True)
    body.append(ground(450, 680, g))
    write("182", w, h, body, "Gelbe Tonnen mit gelbem liegendem Kreuz: Kennzeichnung von besonderen Gebieten und Stellen. Frage 182.")


def q184():
    w, h = 900, 430
    g = 390
    body = background(w, h)
    # barrel with red cross bands and "Sperrgebiet"
    body += barrel(40, g, 1.25)
    s, x = 1.25, 40
    p = lambda dx, dy: f"{f(x + dx * s)},{f(g + dy * s)}"
    body += [
        f'<path d="M{p(40, 0)} L{p(40, -56)} L{p(54, -60)} L{p(54, 0)} Z" fill="{RED}"/>',
        f'<path d="M{p(38, -62)} C{p(70, -80)} {p(110, -100)} {p(128, -114)} L{p(136, -104)} C{p(116, -90)} {p(76, -70)} {p(46, -52)} Z" fill="{RED}"/>',
        f'<path d="M{p(66, -96)} C{p(100, -84)} {p(130, -66)} {p(140, -46)} L{p(130, -42)} C{p(120, -60)} {p(94, -76)} {p(62, -86)} Z" fill="{RED}"/>',
    ]
    body += topmark("cross", 120, 170, YELLOW, 1.0, optional=True, stalk=False)
    # lighted buoy with red band in the base
    polys, top = lighted_buoy(360, g, 1.0)
    body += banded(polys, [(0, h, YELLOW)])
    body.append(f'<rect x="346" y="{g - 50}" width="28" height="50" fill="{RED}" stroke="{INK}" stroke-width="2"/>')
    body.append(text("Sperr-", 300, g - 14, 15, INK, "middle", REGULAR))
    body.append(text("gebiet", 412, g - 14, 15, INK, "middle", REGULAR))
    body += topmark("cross", 360, top, YELLOW, 1.0, optional=True)
    # pillar buoy and spar with red band
    for cx, maker in ((600, pillar), (790, spar)):
        polys, top = maker(cx, g, 1.0)
        body += banded(polys, [(0, top + 70, YELLOW), (top + 70, top + 130, RED), (top + 130, h, YELLOW)])
        body += topmark("cross", cx, top, YELLOW, 1.0)
    body.append(ground(20, 880, g))
    write("184", w, h, body, "Sperrgebiet: gelbe Tonnen mit rotem Band und gelbem Kreuz. Frage 184.")


def q185():
    w, h = 560, 420
    body = background(w, h) + [
        f'<rect x="60" y="40" width="20" height="360" fill="{WHITE}" stroke="{INK}" stroke-width="3"/>',
        f'<path d="M52,44 Q70,14 88,44 Z" fill="{WHITE}" stroke="{INK}" stroke-width="3"/>',
        f'<rect x="80" y="60" width="210" height="140" fill="{YELLOW}"/>',
        f'<rect x="290" y="60" width="210" height="140" fill="{INK}"/>',
        f'<rect x="80" y="200" width="210" height="140" fill="{INK}"/>',
        f'<rect x="290" y="200" width="210" height="140" fill="{YELLOW}"/>',
        f'<rect x="80" y="60" width="420" height="280" fill="none" stroke="{INK}" stroke-width="3"/>',
    ]
    write("185", w, h, body, "Flagge L (Lima): Anhalten. Frage 185.")


def q187():
    body = background(800, 520)
    body += signal_mast(40, 30, 330, 460, False, ["ball", "cone_down", "cone_up"])
    body += signal_mast(430, 30, 330, 460, True, ["light_red", "light_green", "light_white"])
    write("187", 800, 520, body, "Dauernde Sperrung: Ball über zwei Kegeln Spitze an Spitze; nachts Rot-Grün-Weiß. Frage 187.")


def q189():
    body = background(800, 520)
    body += signal_mast(40, 30, 330, 460, False, ["ball", "ball", "cone_down"])
    body += signal_mast(430, 30, 330, 460, True, ["light_red", "light_red", "light_green"])
    write("189", 800, 520, body, "Außergewöhnliche Schifffahrtsbehinderung: zwei Bälle und Kegel Spitze unten; nachts Rot-Rot-Grün. Frage 189.")


def q190():
    w, h = 420, 470
    g = 440
    body = background(w, h)
    polys, top = lighted_buoy(210, g, 1.5)
    body += banded(polys[2:], [(0, h, RED)])
    # base and ring with vertical red-white stripes
    base, ring = polys[0], polys[1]
    stripes = []
    x0, x1 = 210 - 108, 210 + 108
    n = 9
    for i in range(n):
        a, b = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n
        colour = RED if i % 2 == 0 else WHITE
        part = clip_x(base, a, b)
        if len(part) >= 3:
            stripes.append(f'<polygon points="{pts(part)}" fill="{colour}"/>')
    body += stripes + [f'<polygon points="{pts(base)}" fill="none" stroke="{INK}" stroke-width="2.5"/>']
    body += banded([ring], [(0, h, WHITE)])
    body += topmark("ball", 210, top, RED, 1.3, optional=True)
    body.append(ground(60, 360, g))
    write("190", w, h, body, "Mitte-Fahrwasser-Tonne: rot-weiß senkrecht gestreift, roter Ball. Frage 190.")


def clip_x(poly, x0, x1):
    swapped = [(y, x) for x, y in poly]
    return [(x, y) for y, x in clip_slab(swapped, x0, x1)]


def q191():
    w, h = 360, 420
    body = background(w, h) + withy(180, 390, True, 330) + [ground(60, 300, 390)] + water_lines(50, 320, 398)[1:]
    write("191", w, h, body, "Pricke mit Besen abwärts: Steuerbordseite des Fahrwassers. Frage 191.")


def q192():
    w, h = 480, 420
    body = background(w, h) + withy(130, 390, False, 330) + tree(340, 390, 320) + [ground(40, 440, 390)] + water_lines(40, 260, 398)[1:]
    write("192", w, h, body, "Pricke mit Besen aufwärts oder Pricke ohne Besen (Baum): Backbordseite des Fahrwassers. Frage 192.")


def q193():
    w, h = 820, 440
    g = 400
    body = background(w, h)
    polys, top = conical(110, g, 1.15)
    body += banded(polys, [(0, h, GREEN)])
    polys, top = lighted_buoy(350, g, 1.1)
    body += banded(polys, [(0, h, GREEN)])
    body += topmark("cone_up", 350, top, GREEN, 1.1, optional=True)
    polys, top = spar(560, g, 1.0)
    body += banded(polys, [(0, h, GREEN)])
    body += topmark("cone_up", 560, top, GREEN, 1.1)
    body += withy(720, g, True, 300)
    body.append(ground(20, 800, g))
    write("193", w, h, body, "Steuerbordseite: grüne Spitztonne, grüne Leuchttonne und Spiere mit grünem Kegel, Pricke mit Besen abwärts. Frage 193.")


def q194():
    w, h = 940, 440
    g = 400
    body = background(w, h)
    polys, top = can(80, g, 1.1)
    body += banded(polys, [(0, h, RED)])
    polys, top = lighted_buoy(250, g, 0.95)
    body += banded(polys, [(0, h, RED)])
    body += topmark("cylinder", 250, top, RED, 0.95, optional=True)
    polys, top = cone_pillar(420, g, 1.0)
    body += banded(polys, [(0, h, RED)])
    body += topmark("cylinder", 420, top, RED, 0.95, optional=True)
    polys, top = pillar(570, g, 1.0)
    body += banded(polys, [(0, h, RED)])
    body += topmark("cylinder", 570, top, RED, 0.95, optional=True)
    polys, top = spar(690, g, 1.0)
    body += banded(polys, [(0, h, RED)])
    body += topmark("cylinder", 690, top, RED, 0.95)
    body += withy(790, g, False, 280)
    body += tree(880, g, 270)
    body.append(ground(20, 920, g))
    write("194", w, h, body, "Backbordseite: rote Stumpftonne, Leuchttonne, Bakentonnen und Spiere mit rotem Zylinder, Pricke mit Besen aufwärts oder Baum. Frage 194.")


def bifurcation(name, colours, mark, label, title):
    w, h = 440, 480
    g = 450
    body = background(w, h)
    polys, top = lighted_buoy(220, g, 1.5)
    span = g - top
    bands = [(0, top + span * 0.42, colours[0]), (top + span * 0.42, top + span * 0.7, colours[1]), (top + span * 0.7, h, colours[2])]
    body += banded(polys, bands)
    body += topmark(mark, 220, top, colours[0], 1.35)
    num, sub = label
    body += [text(num, 220, g - 44, 26, INK, "middle"), f'<line x1="190" y1="{g - 38}" x2="250" y2="{g - 38}" stroke="{INK}" stroke-width="2.5"/>',
             text(sub, 220, g - 12, 26, INK, "middle")]
    body.append(ground(60, 380, g))
    write(name, w, h, body, title)


CARDINAL = {
    "N": [INK, YELLOW],
    "E": [INK, YELLOW, INK],
    "S": [YELLOW, INK],
    "W": [YELLOW, INK, YELLOW],
}


def four_buoys(name, colours, mark, title, isolated=False):
    w, h = 900, 480
    g = 450
    body = background(w, h)

    def bands_for(top, bottom):
        if isolated:
            # black with a broad red band in the middle
            span = bottom - top
            return [(0, top + span * 0.45, INK), (top + span * 0.45, top + span * 0.68, RED), (top + span * 0.68, h, INK)]
        n = len(colours)
        edges = [top + (bottom - top) * i / n for i in range(n + 1)]
        edges[0], edges[-1] = 0, h
        return [(edges[i], edges[i + 1], colours[i]) for i in range(n)]

    polys, top = lighted_buoy(130, g, 1.05)
    body += banded(polys, bands_for(top, g))
    body += topmark(mark, 130, top, INK, 1.0)
    polys, top = bishop(350, g, 1.05)
    body += banded(polys, bands_for(top, g))
    body += bishop_ribs(350, g, 1.05, None)
    body += topmark(mark, 350, top, INK, 1.0, stalk=True)
    polys, top = pillar(560, g, 1.05)
    body += banded(polys, bands_for(top, g))
    body += topmark(mark, 560, top, INK, 1.0)
    polys, top = spar(750, g, 1.05)
    body += banded(polys, bands_for(top, g))
    body += topmark(mark, 750, top, INK, 1.0)
    body.append(ground(20, 880, g))
    write(name, w, h, body, title)


def light_rows(name, rows, title):
    """Light characteristics: black bar = dark, white triangles = flashes, white blocks = long flash."""
    w, h = 820, 340
    body = background(w, h)
    x0, x1 = 30, 790
    y = 40
    for i, (flashes, long_flashes, period, window) in enumerate(rows):
        if i:
            body.append(text("oder", x0, y + 6, 30, INK))
            y += 34
        scale = (x1 - x0) / window
        body.append(f'<rect x="{x0}" y="{y}" width="{x1 - x0}" height="34" fill="{INK}"/>')
        for t, width in flashes:
            a, b = x0 + t * scale, x0 + (t + width) * scale
            body.append(f'<polygon points="{pts([(a, y + 34), ((a + b) / 2, y + 3), (b, y + 34)])}" fill="{WHITE}"/>')
        for t, width in long_flashes:
            body.append(f'<rect x="{f(x0 + t * scale)}" y="{y + 4}" width="{f(width * scale)}" height="26" fill="{WHITE}"/>')
        if period:
            a, b = x0, x0 + period * scale
            yy = y + 54
            body += [
                f'<line x1="{f(a)}" y1="{yy - 9}" x2="{f(a)}" y2="{yy + 9}" stroke="{INK}" stroke-width="2.5"/>',
                f'<line x1="{f(b)}" y1="{yy - 9}" x2="{f(b)}" y2="{yy + 9}" stroke="{INK}" stroke-width="2.5"/>',
                f'<line x1="{f(a + 2)}" y1="{yy}" x2="{f(b - 2)}" y2="{yy}" stroke="{INK}" stroke-width="2.5"/>',
                f'<polygon points="{pts([(a + 2, yy), (a + 16, yy - 6), (a + 16, yy + 6)])}" fill="{INK}"/>',
                f'<polygon points="{pts([(b - 2, yy), (b - 16, yy - 6), (b - 16, yy + 6)])}" fill="{INK}"/>',
            ]
            small = (b - a) < 190
            label_w, size = (92, 14) if small else (124, 19)
            mid = (a + b) / 2
            body.append(f'<rect x="{f(mid - label_w / 2)}" y="{yy - 12}" width="{label_w}" height="24" fill="{WHITE}"/>')
            body.append(text("Wiederkehr", mid, yy + size * 0.36, size, INK, "middle", REGULAR))
            y += 82
        else:
            y += 56
    write(name, w, y + 20, body, title)


def q204_207():
    window = 30.0
    q = [(t, 0.45) for t in [i * 1.0 for i in range(30)]]
    vq = [(t, 0.28) for t in [i * 0.5 for i in range(60)]]
    light_rows("204", [(q, [], None, window), (vq, [], None, window)],
               "Funkellicht oder schnelles Funkellicht ununterbrochen: Nord-Kardinalzeichen. Frage 204.")

    def groups(n, step, period, window, long=False):
        flashes, longs = [], []
        start = 0.0
        while start < window:
            for i in range(n):
                t = start + i * step
                if t < window:
                    flashes.append((t, step * 0.45))
            if long:
                t = start + n * step + step * 0.2
                if t < window:
                    longs.append((t, min(2.0, window - t)))
            start += period
        return flashes, longs

    f1, _ = groups(3, 1.0, 10, window)
    f2, _ = groups(3, 0.5, 5, window)
    light_rows("205", [(f1, [], 10, window), (f2, [], 5, window)],
               "Funkellicht (3) alle 10 s oder schnelles Funkellicht (3) alle 5 s: Ost-Kardinalzeichen. Frage 205.")
    f1, l1 = groups(6, 1.0, 15, window, True)
    f2, l2 = groups(6, 0.5, 10, window, True)
    light_rows("206", [(f1, l1, 15, window), (f2, l2, 10, window)],
               "Funkellicht (6) + langer Blitz alle 15 s oder schnelles Funkellicht (6) + langer Blitz alle 10 s: Süd-Kardinalzeichen. Frage 206.")
    f1, _ = groups(9, 1.0, 15, window)
    f2, _ = groups(9, 0.5, 10, window)
    light_rows("207", [(f1, [], 15, window), (f2, [], 10, window)],
               "Funkellicht (9) alle 15 s oder schnelles Funkellicht (9) alle 10 s: West-Kardinalzeichen. Frage 207.")


def q260():
    w, h = 440, 440
    cx, cy, r = 300, 320, 50
    d = (-1 / math.sqrt(2), -1 / math.sqrt(2))   # towards north-west
    sx, sy = cx + d[0] * r, cy + d[1] * r
    ex, ey = cx + d[0] * 260, cy + d[1] * 260
    perp = (d[1] * -1, d[0])                      # rotate +90°: barbs towards north-east
    perp = (-perp[0], -perp[1]) if perp[0] < 0 else perp
    body = background(w, h) + [
        f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="{WHITE}" stroke="{INK}" stroke-width="10"/>',
        f'<line x1="{f(sx)}" y1="{f(sy)}" x2="{f(ex)}" y2="{f(ey)}" stroke="{INK}" stroke-width="14" stroke-linecap="round"/>',
    ]
    # full barb at the end, half barb further in (Bft 3 = 1 full + 1 half)
    for back, length in ((0, 90), (46, 48)):
        bx, by = ex - d[0] * back, ey - d[1] * back
        tx, ty = bx + perp[0] * length + d[0] * length * 0.35, by + perp[1] * length + d[1] * length * 0.35
        body.append(f'<line x1="{f(bx)}" y1="{f(by)}" x2="{f(tx)}" y2="{f(ty)}" stroke="{INK}" stroke-width="14" stroke-linecap="round"/>')
    write("260", w, h, body, "Wetterkartensymbol: Wind aus Nordwest, Stärke 3 Bft (ein ganzer und ein halber Strich), wolkenlos. Frage 260.")


def chart_background(w, h):
    out = [f'<rect x="0" y="0" width="{w}" height="{h}" fill="#9DCC6F"/>']
    for i in range(-2, 9):
        x = i * 110
        out.append(f'<path d="M{x},{h + 20} Q{x + 60},{h / 2} {x + 150},-20" fill="none" stroke="#5E9E3E" stroke-width="2"/>')
    for j in range(1, 6):
        y = j * h / 6
        out.append(f'<path d="M-20,{f(y + 40)} Q{w / 2},{f(y - 40)} {w + 20},{f(y + 10)}" fill="none" stroke="#5E9E3E" stroke-width="2"/>')
    return out


def closed_curve(points, colour=INK, width=3):
    """Smooth closed curve through points (Catmull-Rom → cubic Bézier)."""
    n = len(points)
    d = f"M{f(points[0][0])},{f(points[0][1])}"
    for i in range(n):
        p0, p1, p2, p3 = points[i - 1], points[i], points[(i + 1) % n], points[(i + 2) % n]
        c1 = (p1[0] + (p2[0] - p0[0]) / 6, p1[1] + (p2[1] - p0[1]) / 6)
        c2 = (p2[0] - (p3[0] - p1[0]) / 6, p2[1] - (p3[1] - p1[1]) / 6)
        d += f" C{f(c1[0])},{f(c1[1])} {f(c2[0])},{f(c2[1])} {f(p2[0])},{f(p2[1])}"
    return f'<path d="{d} Z" fill="none" stroke="{colour}" stroke-width="{width}"/>'


def ellipse_pts(cx, cy, rx, ry, rot=0, n=10, wobble=0.0):
    out = []
    for i in range(n):
        a = 2 * math.pi * i / n
        k = 1 + wobble * math.sin(3 * a + 1)
        x, y = rx * k * math.cos(a), ry * k * math.sin(a)
        c, s = math.cos(rot), math.sin(rot)
        out.append((cx + x * c - y * s, cy + x * s + y * c))
    return out


def q265():
    w, h = 760, 480
    body = chart_background(w, h)
    body.append(closed_curve(ellipse_pts(390, 230, 330, 190, 0.05, 12, 0.08)))
    body.append(closed_curve(ellipse_pts(400, 235, 190, 90, 0.25, 10, 0.04)))
    body += [text("1025", 92, 92, 22), text("1025", 650, 150, 22), text("1025", 420, 440, 22),
             text("1030", 230, 182, 22), text("1030", 520, 300, 22), text("H", 400, 250, 46, INK, "middle")]
    write("265", w, h, body, "Hochdruckgebiet auf der Nordhalbkugel, Isobaren mit Luftdruckangaben in hPa. Frage 265.")


def q266():
    w, h = 760, 480
    body = chart_background(w, h)
    cx, cy = 430, 190
    for i, (rx, ry) in enumerate([(70, 40), (140, 82), (215, 128), (300, 180), (390, 235)]):
        body.append(closed_curve(ellipse_pts(cx + i * 10, cy + i * 8, rx, ry, -0.2, 12, 0.03)))
    body += [text("990", cx + 62, cy + 62, 21), text("995", cx + 132, cy + 108, 21), text("1000", cx + 176, cy + 154, 21),
             text("1005", cx + 230, cy + 206, 21), text("T", cx, cy + 16, 46, INK, "middle")]
    # warm front (semicircles) towards south-east, cold front (triangles) towards south-west;
    # the symbols point in the direction the fronts move (east)
    def along(p0, p1, p2, t_):
        x = (1 - t_) ** 2 * p0[0] + 2 * (1 - t_) * t_ * p1[0] + t_ * t_ * p2[0]
        y = (1 - t_) ** 2 * p0[1] + 2 * (1 - t_) * t_ * p1[1] + t_ * t_ * p2[1]
        dx = 2 * (1 - t_) * (p1[0] - p0[0]) + 2 * t_ * (p2[0] - p1[0])
        dy = 2 * (1 - t_) * (p1[1] - p0[1]) + 2 * t_ * (p2[1] - p1[1])
        n = math.hypot(dx, dy)
        tx, ty = dx / n, dy / n
        nx, ny = -ty, tx
        if nx < 0:
            nx, ny = -nx, -ny
        return (x, y), (tx, ty), (nx, ny)

    wf = [(cx + 20, cy + 30), (cx + 90, cy + 110), (cx + 150, cy + 200)]
    body.append(f'<path d="M{pts([wf[0]])} Q{pts([wf[1]])} {pts([wf[2]])}" fill="none" stroke="{INK}" stroke-width="5"/>')
    for t_ in (0.25, 0.55, 0.85):
        (x, y), (tx, ty), (nx, ny) = along(*wf, t_)
        r = 12
        half = [(x + r * (math.cos(a) * tx + math.sin(a) * nx), y + r * (math.cos(a) * ty + math.sin(a) * ny))
                for a in [math.pi * i / 12 for i in range(13)]]
        body.append(f'<polygon points="{pts(half)}" fill="{INK}"/>')
    cf = [(cx + 10, cy + 30), (cx - 120, cy + 160), (cx - 330, cy + 220)]
    body.append(f'<path d="M{pts([cf[0]])} Q{pts([cf[1]])} {pts([cf[2]])}" fill="none" stroke="{INK}" stroke-width="5"/>')
    for t_ in (0.15, 0.4, 0.65, 0.9):
        (x, y), (tx, ty), (nx, ny) = along(*cf, t_)
        tri = [(x - tx * 13, y - ty * 13), (x + tx * 13, y + ty * 13), (x + nx * 22, y + ny * 22)]
        body.append(f'<polygon points="{pts(tri)}" fill="{INK}"/>')
    # anticlockwise circulation arrows and direction of movement
    for (x, y, rot) in ((210, 60, 200), (300, 40, 190)):
        body.append(f'<path d="M{x + 60},{y - 6} Q{x + 20},{y - 10} {x},{y + 40}" fill="none" stroke="{INK}" stroke-width="7"/>')
        body.append(f'<polygon points="{pts([(x - 14, y + 30), (x + 4, y + 62), (x + 18, y + 34)])}" fill="{INK}"/>')
    body.append(f'<path d="M560,430 L690,410 L686,396 L730,410 L692,438 L692,424 L562,442 Z" fill="#D8ECC5" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>')
    write("266", w, h, body, "Tiefdruckgebiet auf der Nordhalbkugel mit Warm- und Kaltfront. Frage 266.")


def q284():
    w, h = 420, 520
    body = background(w, h) + [
        f'<path d="M60,30 L120,30" stroke="{INK}" stroke-width="5"/>',
        f'<path d="M90,30 Q74,260 54,500" fill="none" stroke="{INK}" stroke-width="5"/>',
    ]
    # flag N: blue and white chequered 4 x 4
    x0, y0, s = 120, 60, 44
    for r in range(4):
        for c in range(4):
            body.append(f'<rect x="{x0 + c * s}" y="{y0 + r * s}" width="{s}" height="{s}" fill="{BLUE if (r + c) % 2 == 0 else WHITE}"/>')
    body.append(f'<rect x="{x0}" y="{y0}" width="{4 * s}" height="{4 * s}" fill="none" stroke="{INK}" stroke-width="3"/>')
    # flag C: blue, white, red, white, blue
    y1 = y0 + 4 * s + 40
    for i, (c, hh) in enumerate([(BLUE, 34), (WHITE, 34), (RED, 40), (WHITE, 34), (BLUE, 34)]):
        top = y1 + sum(v for _, v in [(BLUE, 34), (WHITE, 34), (RED, 40), (WHITE, 34), (BLUE, 34)][:i])
        body.append(f'<rect x="{x0}" y="{top}" width="{4 * s}" height="{hh}" fill="{c}"/>')
    body.append(f'<rect x="{x0}" y="{y1}" width="{4 * s}" height="176" fill="none" stroke="{INK}" stroke-width="3"/>')
    body += [f'<line x1="90" y1="34" x2="{x0}" y2="{y0}" stroke="{INK}" stroke-width="2.5"/>',
             f'<line x1="78" y1="{y0 + 4 * s}" x2="{x0}" y2="{y0 + 4 * s}" stroke="{INK}" stroke-width="2.5"/>',
             f'<line x1="74" y1="{y1}" x2="{x0}" y2="{y1}" stroke="{INK}" stroke-width="2.5"/>']
    write("284", w, h, body, "Flaggensignal N über C: Fahrzeug in Seenot. Frage 284.")


def q285():
    w, h = 760, 520
    body = background(w, h)
    for x0, ball_first in ((80, True), (430, False)):
        body += [f'<path d="M{x0},30 L{x0 + 60},30" stroke="{INK}" stroke-width="5"/>',
                 f'<path d="M{x0 + 30},30 Q{x0 + 14},260 {x0 - 6},500" fill="none" stroke="{INK}" stroke-width="5"/>']
        ball_y, flag_y = (120, 210) if ball_first else (230, 70)
        body.append(f'<line x1="{x0 + 30}" y1="34" x2="{x0 + 70}" y2="{ball_y - 46 if ball_first else flag_y}" stroke="{INK}" stroke-width="2.5"/>')
        body.append(f'<circle cx="{x0 + 70}" cy="{ball_y}" r="44" fill="{INK}"/>')
        body.append(f'<rect x="{x0 + 70}" y="{flag_y}" width="180" height="140" fill="{GREY}" stroke="{INK}" stroke-width="3"/>')
        body.append(f'<line x1="{x0 + 70}" y1="{ball_y + 44 if ball_first else flag_y + 140}" x2="{x0 + 70}" y2="{flag_y if ball_first else ball_y - 44}" stroke="{INK}" stroke-width="2.5"/>')
    write("285", w, h, body, "Seenotsignal: viereckige Flagge mit einem Ball darüber oder darunter. Frage 285.")


def build_all():
    q122_123()
    q176()
    q177()
    q179()
    q180()
    q182()
    q184()
    q185()
    q187()
    q189()
    q190()
    q191()
    q192()
    q193()
    q194()
    bifurcation("195", [GREEN, RED, GREEN], "cone_up", ("119", "HN 2"),
                "Abzweigung: grün-rot-grün mit grünem Kegel, Steuerbordseite des durchgehenden Fahrwassers. Frage 195.")
    bifurcation("196", [RED, GREEN, RED], "cylinder", ("84", "GN 15"),
                "Abzweigung: rot-grün-rot mit rotem Zylinder, Backbordseite des durchgehenden Fahrwassers. Frage 196.")
    four_buoys("200", CARDINAL["N"], "N", "Nord-Kardinalzeichen: schwarz über gelb, zwei Kegel Spitzen oben. Frage 200.")
    four_buoys("201", CARDINAL["E"], "E", "Ost-Kardinalzeichen: schwarz-gelb-schwarz, Kegel Grundfläche an Grundfläche. Frage 201.")
    four_buoys("202", CARDINAL["S"], "S", "Süd-Kardinalzeichen: gelb über schwarz, zwei Kegel Spitzen unten. Frage 202.")
    four_buoys("203", CARDINAL["W"], "W", "West-Kardinalzeichen: gelb-schwarz-gelb, Kegel Spitze an Spitze. Frage 203.")
    four_buoys("208", None, "balls", "Einzelgefahrenzeichen: schwarz mit rotem Band, zwei schwarze Bälle. Frage 208.", isolated=True)
    q204_207()
    q260()
    q265()
    q266()
    q284()
    q285()


build_all()
print("ok")
