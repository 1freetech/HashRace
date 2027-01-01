#!/usr/bin/env python3
"""Paints the fishing art: Godot/art/fishing/fish_atlas.png and tackle_atlas.png.

Every fish is painted from its own outline: a body curve, fins with rays, a
shaded flank and the markings of the real species. All art is original.
The order of FISH matches SPECIES in Godot/systems/fishing.gd
(tools/test_fishing_contract.py checks both).

Run: python3 tools/generate_fishing_art.py [--check]
"""
from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "Godot" / "art" / "fishing"
CELL = (112, 64)
COLUMNS = 5
X0 = 8.0  # the snout


def hexc(text: str) -> np.ndarray:
    return np.array([int(text[i:i + 2], 16) for i in (0, 2, 4)], float) / 255.0


def smooth(points, x):
    """A smooth curve through (x, y) points (monotone cubic)."""
    px = np.array([p[0] for p in points], float)
    py = np.array([p[1] for p in points], float)
    h = np.diff(px)
    d = np.diff(py) / h
    m = np.zeros(len(px))
    m[0], m[-1] = d[0], d[-1]
    for i in range(1, len(px) - 1):
        m[i] = 0.0 if d[i - 1] * d[i] <= 0 else 2.0 * d[i - 1] * d[i] / (d[i - 1] + d[i])
    x = np.clip(np.asarray(x, float), px[0], px[-1])
    i = np.clip(np.searchsorted(px, x, side="right") - 1, 0, len(h) - 1)
    t = (x - px[i]) / h[i]
    return ((1 + 2 * t) * (1 - t) ** 2 * py[i] + t * (1 - t) ** 2 * h[i] * m[i]
            + t * t * (3 - 2 * t) * py[i + 1] + t * t * (t - 1) * h[i] * m[i + 1])


def inside(poly, X, Y):
    poly = np.asarray(poly, float)
    hit = np.zeros(X.shape, bool)
    j = len(poly) - 1
    for i in range(len(poly)):
        xi, yi = poly[i]
        xj, yj = poly[j]
        cross = ((yi > Y) != (yj > Y)) & (X < (xj - xi) * (Y - yi) / ((yj - yi) or 1e-9) + xi)
        hit ^= cross
        j = i
    return hit


def noise(X, Y, seed):
    v = np.sin(X * 127.1 + Y * 311.7 + seed * 74.7) * 43758.5453
    return v - np.floor(v)


class Canvas:
    def __init__(self, size=CELL):
        self.w, self.h = size
        self.rgb = np.zeros((self.h, self.w, 3))
        self.a = np.zeros((self.h, self.w), bool)
        ys, xs = np.mgrid[0:self.h, 0:self.w]
        self.X, self.Y = xs + 0.5, ys + 0.5

    def put(self, mask, color):
        self.rgb[mask] = color if np.ndim(color) == 1 else color[mask]
        self.a |= mask

    def line(self, pts, color, thick=0.7, clip=None):
        for (x0, y0), (x1, y1) in zip(pts[:-1], pts[1:]):
            dx, dy = x1 - x0, y1 - y0
            t = np.clip(((self.X - x0) * dx + (self.Y - y0) * dy) / max(dx * dx + dy * dy, 1e-6), 0, 1)
            m = np.hypot(self.X - x0 - t * dx, self.Y - y0 - t * dy) <= thick
            if clip is not None:
                m &= clip
            self.put(m, color)

    def disc(self, x, y, r, color, ry=None, clip=None):
        m = ((self.X - x) / r) ** 2 + ((self.Y - y) / (ry or r)) ** 2 <= 1.0
        if clip is not None:
            m &= clip
        self.put(m, color)

    def outline(self, color):
        a = self.a
        grown = a.copy()
        grown[1:] |= a[:-1]
        grown[:-1] |= a[1:]
        grown[:, 1:] |= a[:, :-1]
        grown[:, :-1] |= a[:, 1:]
        self.put(grown & ~a, color)

    def image(self):
        out = np.zeros((self.h, self.w, 4), np.uint8)
        out[..., :3] = np.clip(np.rint(self.rgb * 255), 0, 255)
        out[..., 3] = np.where(self.a, 255, 0)
        out[~self.a] = 0
        return Image.fromarray(out, "RGBA")


# Body outlines: (share of the body from the snout, height above / below the
# middle line as a share of the body length).
TROUT = [(0, .008, .012), (.05, .045, .040), (.16, .092, .078), (.38, .128, .118), (.60, .108, .098), (.82, .056, .050), (1, .044, .040)]
SALMON = [(0, .010, .014), (.05, .050, .046), (.16, .104, .090), (.38, .150, .136), (.60, .126, .112), (.82, .062, .054), (1, .048, .044)]
BASS = [(0, .012, .022), (.05, .056, .060), (.16, .118, .108), (.36, .172, .150), (.60, .140, .124), (.82, .070, .062), (1, .056, .052)]
PERCH = [(0, .010, .014), (.05, .056, .046), (.16, .128, .092), (.34, .184, .134), (.60, .138, .112), (.82, .062, .054), (1, .048, .044)]
SUNFISH = [(0, .010, .016), (.06, .084, .074), (.18, .196, .166), (.42, .272, .246), (.66, .216, .196), (.86, .088, .080), (1, .070, .066)]
CARP = [(0, .014, .018), (.05, .058, .050), (.16, .134, .106), (.36, .206, .166), (.60, .166, .136), (.82, .080, .068), (1, .064, .058)]
CATFISH = [(0, .026, .024), (.05, .060, .050), (.16, .102, .098), (.34, .128, .134), (.58, .104, .110), (.82, .062, .062), (1, .050, .046)]
PIKE = [(0, .010, .010), (.06, .022, .022), (.18, .048, .046), (.30, .072, .070), (.55, .082, .080), (.78, .064, .058), (.90, .040, .036), (1, .034, .032)]
WALLEYE = [(0, .010, .014), (.05, .044, .040), (.16, .096, .080), (.36, .134, .110), (.60, .112, .094), (.82, .058, .050), (1, .044, .040)]
MACKEREL = [(0, .008, .008), (.06, .042, .040), (.20, .088, .084), (.42, .112, .108), (.66, .080, .076), (.88, .028, .026), (1, .020, .020)]
SNAPPER = [(0, .010, .020), (.05, .076, .050), (.15, .170, .110), (.32, .218, .152), (.58, .164, .124), (.82, .070, .060), (1, .054, .050)]
GROUPER = [(0, .018, .034), (.05, .074, .080), (.16, .152, .142), (.36, .204, .186), (.60, .170, .156), (.82, .098, .090), (1, .080, .076)]
STURGEON = [(0, .006, .006), (.08, .024, .016), (.18, .056, .048), (.32, .088, .078), (.58, .074, .066), (.82, .040, .034), (1, .024, .022)]
MOON = [(0, .014, .020), (.05, .098, .094), (.16, .238, .224), (.40, .340, .324), (.66, .262, .246), (.88, .080, .074), (1, .050, .046)]
FLAT = [(0, .014, .014), (.06, .070, .068), (.18, .156, .152), (.44, .216, .212), (.70, .160, .156), (.88, .064, .062), (1, .050, .048)]

FISH = [
    dict(id="bluegill", body=SUNFISH, long=60, back="3f5a52", side="6f8f6a", belly="e8a04a", fin="56705c",
         tail="notch", dorsal=(.24, .84, .150, "both"), marks=["bars:6:.16", "ear", "scales"], cheek="4f8fb0"),
    dict(id="perch", body=PERCH, long=70, back="5f6b2f", side="c9b04a", belly="f2ead0", fin="7a7440", low="e0702c",
         tail="notch", dorsal=(.26, .52, .120, "spiny"), dorsal2=(.56, .82, .090), marks=["bars:7:.52", "scales"]),
    dict(id="largemouth", body=BASS, long=74, back="3f5a34", side="7d9a55", belly="eef0dc", fin="5d7046",
         tail="notch", dorsal=(.30, .54, .078, "spiny"), dorsal2=(.55, .80, .100), marks=["band:.55", "scales"], jaw=.17),
    dict(id="smallmouth", body=BASS, long=72, back="55492c", side="a08a50", belly="ece0c0", fin="6e5c38",
         tail="notch", dorsal=(.30, .56, .074, "spiny"), dorsal2=(.56, .80, .096), marks=["bars:8:.40", "scales"], jaw=.12, eye="c0402c"),
    dict(id="carp", body=CARP, long=72, back="6a5228", side="b98f44", belly="ecd9a4", fin="8a6434", low="b8622e",
         tail="fork", dorsal=(.36, .82, .120, "sail"), marks=["net"], barbels=1),
    dict(id="catfish", body=CATFISH, long=76, back="4a525a", side="838e94", belly="e8e8e0", fin="5e676e",
         tail="fork", dorsal=(.28, .40, .130, "soft"), adipose=1, anal=(.56, .84, .080), marks=["specks:34:3a4046"], barbels=4),
    dict(id="rainbow", body=TROUT, long=76, back="4f6a4c", side="b9c3b4", belly="f4f1ea", fin="8a8f72",
         tail="notch", dorsal=(.42, .58, .110, "soft"), adipose=1, marks=["blush:d9607a", "specks:95:2c342e"]),
    dict(id="brown", body=TROUT, long=76, back="5a4426", side="b98d47", belly="f0dfa8", fin="8f6a34",
         tail="square", dorsal=(.42, .58, .110, "soft"), adipose=1, marks=["halos"]),
    dict(id="salmon", body=SALMON, long=80, back="3e5f66", side="b4c2c4", belly="f6f5ef", fin="5c7276",
         tail="fork", dorsal=(.44, .58, .110, "soft"), adipose=1, marks=["specks:46:27383c", "scales"], jaw=.12),
    dict(id="walleye", body=WALLEYE, long=78, back="4c4a26", side="b39b44", belly="f4efdc", fin="7c6d36",
         tail="fork", dorsal=(.27, .50, .120, "spiny"), dorsal2=(.55, .78, .090), marks=["bars:6:.26", "scales"], eye="e8ecd8", jaw=.12),
    dict(id="laketrout", body=TROUT, long=80, back="3d4c44", side="75877a", belly="e6e6da", fin="6b6f58", low="d07a44",
         tail="fork", dorsal=(.44, .58, .110, "soft"), adipose=1, marks=["pale:80"]),
    dict(id="pike", body=PIKE, long=86, back="3f5230", side="71864a", belly="ece8c8", fin="8a5a30",
         tail="fork", dorsal=(.72, .86, .110, "soft"), anal=(.74, .86, .095), marks=["dashes"], jaw=.13),
    dict(id="char", body=TROUT, long=76, back="33504e", side="6f8c84", belly="e8623a", fin="d0522e", low="e0562e",
         tail="notch", dorsal=(.42, .58, .110, "soft"), adipose=1, marks=["pale:46"], rim=1),
    dict(id="mackerel", body=MACKEREL, long=80, back="1f5f78", side="9fc6cc", belly="f7faf8", fin="3b6d7c",
         tail="lunate", dorsal=(.28, .42, .090, "spiny"), dorsal2=(.60, .70, .060), marks=["waves"], finlets=1),
    dict(id="striper", body=BASS, long=80, back="41566a", side="c3ced2", belly="fbfbf6", fin="66788a",
         tail="fork", dorsal=(.28, .48, .100, "spiny"), dorsal2=(.54, .74, .090), marks=["lines", "scales"], jaw=.10),
    dict(id="snapper", body=SNAPPER, long=72, back="a83a30", side="de6e58", belly="f7d2c0", fin="c84a3a",
         tail="notch", dorsal=(.24, .82, .110, "both"), marks=["scales"], eye="d8402c"),
    dict(id="flounder", body=FLAT, long=66, back="7a6440", side="937a50", belly="80693f", fin="a08a60",
         tail="round", dorsal=(.10, .92, .095, "fringe"), anal=(.16, .92, .095), marks=["blotch"], flat=1),
    # The legends, one for each kind of water.
    dict(id="genesis", body=CARP, long=80, back="b8780c", side="ffc93c", belly="fff2b8", fin="f0902a", low="f0782a",
         tail="fork", dorsal=(.36, .82, .140, "sail"), marks=["net"], barbels=1, legend=1),
    dict(id="halving", body=STURGEON, long=80, back="2f3e55", side="7f95ad", belly="f0efe6", fin="566a84",
         tail="shark", dorsal=(.72, .82, .090, "soft"), anal=(.76, .84, .070), marks=["scutes"], barbels=2, legend=1),
    dict(id="coldstorage", body=PIKE, long=87, back="2c6a8c", side="8fd0e6", belly="f2fcff", fin="4fa4c8",
         tail="fork", dorsal=(.72, .86, .120, "soft"), anal=(.74, .86, .105), marks=["dashes"], jaw=.13, legend=1),
    dict(id="deepreserve", body=SALMON, long=84, back="2e2350", side="6a5bb0", belly="cfd6f6", fin="8a5cc8", low="b46ae0",
         tail="fork", dorsal=(.44, .58, .120, "soft"), adipose=1, marks=["pale:60"], legend=1),
    dict(id="dockside", body=GROUPER, long=80, back="2f3a26", side="6f7a42", belly="d8cf9a", fin="505a34",
         tail="round", dorsal=(.26, .82, .110, "both"), marks=["bars:5:.34", "pale:36"], jaw=.18, legend=1),
    dict(id="moonfish", body=MOON, long=62, back="30508e", side="8aa4d8", belly="f2a0a0", fin="e8402e", low="e8402e",
         tail="lunate", dorsal=(.26, .86, .160, "blade"), marks=["pale:40", "scales"], eye="f6d23c", legend=1),
]


def fin_shape(kind, x0, x1, tall, edge, up):
    """A fin standing on the body's edge from x0 to x1."""
    xs = np.linspace(x0, x1, 15)
    base = edge(xs)
    u = (xs - x0) / (x1 - x0)
    if kind == "spiny":
        h = np.sin(np.clip(u * 1.15 + .12, 0, 1) * np.pi) ** .6 * (1 - .22 * (np.arange(15) % 2))
    elif kind == "both":
        h = np.where(u < .55, .72 * (1 - .20 * (np.arange(15) % 2)) * np.clip(u * 6 + .3, 0, 1), np.sin(np.clip((u - .45) / .55, 0, 1) * np.pi) ** .7)
        h = np.maximum(h, np.where(u < .55, .3, 0))
    elif kind == "sail":
        h = np.clip(u * 9 + .2, 0, 1) * (1 - .62 * u ** .7)
    elif kind == "blade":
        h = np.clip(u * 5 + .1, 0, 1) * np.where(u < .3, 1 - .8 * (u / .3), .2 + .1 * np.sin(u * 6))
    elif kind == "fringe":
        h = np.sin(np.clip(u, 0, 1) * np.pi) ** .55 * (1 - .10 * (np.arange(15) % 2))
    else:
        h = np.clip(u * 3.4 + .25, 0, 1) * (1 - .55 * u)
    lean = tall * (.32 if kind in ("soft", "sail", "blade") else .14)
    tip = [(x + lean * k, b - up * tall * k) for x, b, k in zip(xs, base, h)]
    foot = [(x, b + up * 2.5) for x, b in zip(xs[::-1], base[::-1])]
    return tip + foot


def paint(spec) -> Image.Image:
    c = Canvas()
    long = float(spec["long"])
    mid = 33.0 if spec.get("legend") or spec["body"] in (SUNFISH, MOON) else 32.0
    prof = spec["body"]
    flat = bool(spec.get("flat"))

    def top(x):
        return mid - long * smooth([(p[0], p[1]) for p in prof], (np.asarray(x) - X0) / long)

    def low(x):
        return mid + long * smooth([(p[0], p[2]) for p in prof], (np.asarray(x) - X0) / long)

    back, side, belly = hexc(spec["back"]), hexc(spec["side"]), hexc(spec["belly"])
    fin = hexc(spec["fin"])
    lowfin = hexc(spec.get("low", spec["fin"]))
    ink = back * .34
    end = X0 + long
    th, bh = float(mid - top(end)), float(low(end) - mid)
    X, Y = c.X, c.Y

    def fill_fin(poly, color, root, spread):
        m = inside(poly, X, Y)
        ang = np.arctan2(Y - root[1], X - root[0])
        ray = np.abs(((ang * spread) % 1.0) - .5) < .17
        far = np.clip(np.hypot(X - root[0], Y - root[1]) / 22.0, 0, 1)
        shade = color * (1.08 - .18 * far[..., None])
        shade = np.where(ray[..., None], shade * .74, shade)
        c.put(m, np.clip(shade, 0, 1))
        return m

    # Tail.
    span, reach = long * .150, long * .175
    kind = spec["tail"]
    cut = {"fork": .55, "notch": .84, "square": .97, "round": 1.12, "lunate": .30, "shark": .52}[kind]
    if kind == "lunate":
        span, reach = long * .200, long * .150
    up, dn = (span * 1.35, span * .62) if kind == "shark" else (span, span * .96)
    r_up = reach * (1.42 if kind == "shark" else 1.0)
    tail = [(end - 3, mid - th), (end + reach * .35, mid - up * .62), (end + r_up * .9, mid - up), (end + r_up, mid - up * .92),
            (end + reach * (cut + .10), mid - up * .40), (end + reach * cut, mid), (end + reach * (cut + .10), mid + dn * .40),
            (end + reach, mid + dn * .92), (end + reach * .9, mid + dn), (end + reach * .35, mid + dn * .62), (end - 3, mid + bh)]
    if kind == "round":
        tail = [(end - 3, mid - th)] + [(end + reach * np.cos(a) * 1.02, mid + span * .92 * np.sin(a)) for a in np.linspace(-1.35, 1.35, 13)] + [(end - 3, mid + bh)]
    fill_fin(tail, lowfin if "low" in spec and not spec.get("legend") else fin, (end - 14, mid), 9.0)

    # Fins on the edges.
    def edge_fin(rng, tall, shape, upper, color):
        a, b = X0 + rng[0] * long, X0 + rng[1] * long
        poly = fin_shape(shape, a, b, tall * long, top if upper else low, 1 if upper else -1)
        fill_fin(poly, color, ((a + b) / 2 - tall * long * .5, mid + (18 if upper else -18)), 10.0)

    d = spec["dorsal"]
    edge_fin(d[:2], d[2], d[3], True, fin)
    if "dorsal2" in spec:
        edge_fin(spec["dorsal2"][:2], spec["dorsal2"][2], "soft", True, fin)
    if spec.get("adipose"):
        edge_fin((.80, .86), .045, "soft", True, fin)
    a = spec.get("anal", (.64, .78, .085))
    edge_fin(a[:2], a[2], "fringe" if flat or a[1] - a[0] > .2 else "soft", False, lowfin)
    if not flat:
        edge_fin((.44, .52) if prof is not PIKE else (.52, .59), .085, "soft", False, lowfin)
    if spec.get("finlets"):
        for k in range(5):
            x = X0 + long * (.74 + k * .045)
            for s, e in ((1, top), (-1, low)):
                y = float(e(x))
                c.put(inside([(x, y + s), (x + 3.4, y - s * 2.4), (x + 3.0, y + s)], X, Y), fin)

    # Body.
    s = (X - X0) / long
    t_y, b_y = top(X), low(X)
    body = (X >= X0) & (X <= end + .5) & (Y >= t_y) & (Y <= b_y)
    v = np.where(Y < mid, (Y - mid) / np.maximum(mid - t_y, .5), (Y - mid) / np.maximum(b_y - mid, .5))
    dither = (((X.astype(int) + Y.astype(int)) % 2) - .5) * .055
    if flat:
        tone = side + (back - side) * np.clip(np.abs(v) * 1.1 - .2, 0, 1)[..., None]
    else:
        w = np.clip((v + dither + 1.0) / 2.0, 0, 1)
        q = np.round(w * 9) / 9
        tone = np.where(q[..., None] < .42, back + (side - back) * np.clip(q / .42, 0, 1)[..., None],
                        side + (belly - side) * np.clip((q - .42) / .36, 0, 1)[..., None])
        tone = tone * (1 - .20 * np.clip((v - .72) / .28, 0, 1)[..., None])
    c.put(body, np.clip(tone, 0, 1))
    head = s < .24
    ground = c.rgb.copy()

    def tint(mask, color, k):
        c.rgb[mask] = c.rgb[mask] * (1 - k) + np.asarray(color) * k

    def blob(x, y, n):
        return (X - x > -.1) & (X - x < n - .9) & (Y - y > -.1) & (Y - y < n - .9)

    for mark in spec["marks"]:
        part = mark.split(":")
        flank = body & ~head
        if part[0] == "scales":
            row = (Y.astype(int) // 2)
            m = flank & (Y.astype(int) % 2 == 0) & ((X.astype(int) + (row % 2) * 2) % 4 == 0) & (v < .55)
            tint(m, back, .22)
        elif part[0] == "net":
            u, w2 = X + (np.floor(Y / 4) % 2) * 3, Y
            m = flank & (np.abs(((u % 6) - 3)) + np.abs((w2 % 4) - 2) * 1.2 > 3.3)
            tint(m & (np.abs(v) < .86), back, .42)
            hi = flank & (np.abs((u % 6) - 2.5) < .6) & (np.abs((w2 % 4) - 1.5) < .6) & (v > -.8) & (v < .5)
            tint(hi, (1, 1, .92), .38)
        elif part[0] == "bars":
            n, k = int(part[1]), float(part[2])
            for i in range(n):
                cx = .27 + .62 * i / max(n - 1, 1)
                m = flank & (np.abs(s - cx + .012 * np.sin(v * 3 + i)) < .026 * (1.15 - .55 * np.clip(v, 0, 1))) & (v < .52)
                tint(m, back * .72, k)
        elif part[0] == "band":
            wob = (noise(np.floor(X / 3), 0 * X, 3) - .5) * .34
            tint(body & (s > .05) & (np.abs(v + .02) < .20 + wob * .5), back * .55, float(part[1]))
        elif part[0] == "lines":
            for i, lv in enumerate(np.linspace(-.72, .42, 7)):
                gap = noise(np.floor(X / 9), 0 * X + i, 5) > (.86 if i < 5 else .62)
                tint(flank & (np.abs(Y - (mid + lv * np.where(lv < 0, mid - t_y, b_y - mid))) < .55) & ~gap & (b_y - t_y > 13 - i % 2 * 5), back * .5, .8)
        elif part[0] == "blush":
            tint(body & (s > .10) & (np.abs(v + .04) < .22), hexc(part[1]), .55)
            tint(body & (s > .10) & (np.abs(v + .04) < .10), hexc(part[1]), .35)
        elif part[0] == "waves":
            tint(flank & (v < -.12) & (np.sin(X * .95 + 1.6 * np.sin(Y * .9)) > .15), back * .42, .85)
        elif part[0] == "scutes":
            for lv, size in ((-.98, 2.2), (.10, 1.6), (.92, 1.4)):
                for i in range(11):
                    x = X0 + long * (.22 + .068 * i)
                    y = mid + lv * float((mid - top(x)) if lv < 0 else (low(x) - mid))
                    c.put((np.abs(X - x) / (size + .6) + np.abs(Y - y) / size <= 1) & (body | (Y < mid)), side * .55 + .45)
        elif part[0] == "blotch":
            for i in range(26):
                x, y = X0 + long * (.10 + .84 * noise(i, 1., 2)), mid + (noise(i, 2., 4) - .5) * long * .40
                r = 1.4 + 2.6 * noise(i, 3., 6)
                col = back * .62 if i % 3 else np.minimum(side * 1.32, 1)
                tint(body & (np.hypot(X - x, (Y - y) * 1.2) < r), col, .62)
        elif part[0] in ("specks", "pale", "halos", "dashes"):
            count = int(part[1]) if len(part) > 1 else 44
            for i in range(count):
                x = X0 + long * (.15 + .83 * noise(i, 1., 7))
                lv = -.94 + 1.42 * noise(i, 2., 9)
                y = mid + lv * float((mid - top(x)) if lv < 0 else (low(x) - mid))
                px, py = np.floor(x) + .5, np.floor(y) + .5
                if part[0] == "specks":
                    m = blob(px, py, 2 if i % 3 == 0 else 1)
                    tint(m & body, hexc(part[2]), .85)
                elif part[0] == "pale":
                    m = blob(px, py, 2 if i % 3 == 0 else 1)
                    tint(m & body, np.minimum(side * .4 + .62, 1), .72)
                elif part[0] == "dashes":
                    tint((np.abs(X - px) <= 1.6) & (np.abs(Y - py) <= .6) & body & (s > .2), np.minimum(belly * 1.02, 1), .70)
                else:
                    m = np.hypot(X - px, Y - py)
                    tint((m <= 1.7) & body, np.minimum(belly * 1.05, 1), .55)
                    tint((m <= .9) & body, hexc("b8321e") if i % 3 == 0 else hexc("2c2014"), .92)
    # The long shine on the upper flank.
    if not flat:
        shine = body & (np.abs(v + .46) < .075) & (s > .10) & (s < .86) & (noise(np.floor(X / 5), 0 * X, 11) > .16)
        tint(shine, (1, 1, 1), .34)

    # Head: a smoother cheek, the gill cover, mouth and eye.
    gill = X0 + long * .235
    curve = 3.4 * (1 - np.clip(v, -1, 1) ** 2)
    c.rgb[body & (X < gill + curve - .8)] = ground[body & (X < gill + curve - .8)]
    if "cheek" in spec:
        tint(body & (s < .22) & (v > .05) & (np.sin(X * .9 + Y * 1.3) > .2), hexc(spec["cheek"]), .6)
    if not flat:
        tint(body & (np.abs(X - gill - curve) < .62) & (np.abs(v) < .84), ink, .72)
        tint(body & (np.abs(X - gill - curve + 1.2) < .6) & (np.abs(v + .1) < .6), (1, 1, 1), .22)
    if "ear" in spec["marks"]:
        c.disc(gill + 4.2, mid - long * .050, 2.7, ink * .7, 2.1, body)
    jaw = float(spec.get("jaw", .07))
    c.line([(X0 - .5, mid + .8), (X0 + long * jaw * .6, mid + 1.6), (X0 + long * jaw, mid + 2.8)], ink, .55, body)
    ex = X0 + long * (.125 if prof is not PIKE else .150)
    ey = float(mid + (top(ex) - mid) * (.48 if not flat else .55))
    c.disc(ex, ey, 2.9, ink)
    c.disc(ex, ey, 2.2, hexc(spec.get("eye", "e8c860")))
    c.disc(ex, ey, 1.35, ink * .4)
    c.put((np.floor(X) == np.floor(ex - .9)) & (np.floor(Y) == np.floor(ey - .9)), np.array([1., 1., 1.]))
    if flat:
        ey2 = mid - 1.5
        c.disc(ex + 5, ey2, 2.6, ink)
        c.disc(ex + 5, ey2, 1.9, hexc("e8c860"))
        c.disc(ex + 5, ey2, 1.1, ink * .4)

    # The breast fin lies over the body.
    px, py = gill + 4.6, mid + long * (.052 if prof not in (SUNFISH, MOON) else .040)
    size = long * .135
    leaf = [(px, py - 1.6), (px + size * .62, py - size * .06), (px + size, py + size * .30), (px + size * .74, py + size * .46), (px + size * .28, py + size * .30), (px, py + 1.6)]
    m = fill_fin(leaf, np.clip(lowfin * 1.10, 0, 1), (px - 6, py - 2), 8.0)
    edge = m & ~(np.roll(m, 1, 0) & np.roll(m, -1, 0) & np.roll(m, 1, 1) & np.roll(m, -1, 1))
    tint(edge, ink, .62)
    c.outline(ink)
    # Whiskers, thin and outside the outline.
    for k in range(int(spec.get("barbels", 0))):
        many = spec["barbels"] > 2
        bx = X0 + (3.0 + k * 1.9 if many else 2.5 + k * 3.0 + (5 if prof is STURGEON else 0))
        fall = 11.0 - k * 1.7 if many else 5.0
        root = float(low(bx)) + .3
        c.line([(bx, root), (bx - 1.8, root + fall * .5), (bx - 1.0, root + fall)], ink * 1.5, .5)
    return c.image()


# ---------------------------------------------------------------------------
# Things that are not fish
# ---------------------------------------------------------------------------

def paint_boot() -> Image.Image:
    c = Canvas()
    X, Y = c.X, c.Y
    hide, dark, light = hexc("6e4a2c"), hexc("4a2f1a"), hexc("93683f")
    shaft = [(36, 10), (60, 8), (62, 30), (64, 36), (78, 39), (88, 44), (90, 51), (36, 51), (35, 34)]
    m = inside(shaft, X, Y)
    c.put(m, hide)
    c.rgb[m & (X < 42)] = dark
    c.rgb[m & (np.abs(X - 50 - (Y - 20) * .10) < 2.4) & (Y < 36)] = light
    c.rgb[m & (Y > 38) & (np.abs(Y - 41 - (X - 64) * .16) < 1.2) & (X > 62)] = light
    c.put(inside([(34, 51), (91, 50), (92, 56), (60, 57), (58, 55), (52, 55), (51, 58), (34, 58)], X, Y), hexc("2a221c"))
    c.put(inside([(35, 8), (61, 6), (62, 12), (35, 14)], X, Y), light)
    c.put(inside([(38, 9), (59, 7.4), (59, 10), (38, 11.6)], X, Y), hexc("2a1a10"))
    for k in range(4):
        y = 18 + k * 5
        c.line([(50, y), (61, y - 1)], hexc("e2d3b0"), .7, m)
        c.line([(50, y + 3), (61, y - 1)], hexc("cbb98f"), .5, m)
    for x, y in ((73, 43), (80, 46), (67, 41)):
        c.disc(x, y, 1.6, dark, 1.0, m)
    # Pond weed over the top and a drip.
    for k, (x, w) in enumerate(((37, 14), (44, 9), (57, 17))):
        c.line([(x, 8), (x - 2, 8 + w * .5), (x + 1.5, 8 + w)], hexc("4f8a3a") if k % 2 else hexc("6fa84a"), 1.1)
    c.outline(hexc("1c120a"))
    return c.image()


def paint_hashboard() -> Image.Image:
    c = Canvas()
    X, Y = c.X, c.Y
    a = -.16
    u = (X - 56) * np.cos(a) + (Y - 32) * np.sin(a)
    v = -(X - 56) * np.sin(a) + (Y - 32) * np.cos(a)
    board = (np.abs(u) < 42) & (np.abs(v) < 16)
    c.put(board, hexc("1f6a44"))
    c.rgb[board & (v < -13)] = hexc("2f8a5a")
    c.rgb[board & (np.abs(v - 14) < .7)] = hexc("d8b04a")
    cu, cv = (u + 42) % 7.6, (v + 12) % 8.0
    chip = board & (cu > 1.6) & (cu < 6.4) & (cv > 1.6) & (cv < 6.2) & (np.abs(v) < 12) & (u < 30)
    c.rgb[chip] = hexc("23282c")
    c.rgb[chip & (cu < 3) & (cv < 3)] = hexc("6b757c")
    c.rgb[board & (u > 32) & (u < 39) & (np.abs(v) < 9)] = hexc("d8dcd8")
    c.rgb[board & (u > 33) & (u < 38) & (np.abs(v) < 8) & ((v.astype(int) % 3) == 0)] = hexc("5a6066")
    rust = board & (noise(np.floor(X / 3), np.floor(Y / 3), 8) > .90)
    c.rgb[rust] = hexc("9a5a2c")
    for x0, x1, k in ((22, 40, 0), (58, 70, 1), (80, 88, 2)):
        c.line([(x0, 18), ((x0 + x1) / 2, 34 + k * 3), (x0 + 3, 50 + k * 2)], hexc("5a9440"), 1.3)
        c.line([(x0 + 4, 20), (x1, 33)], hexc("3f7a34"), 1.0)
    c.outline(hexc("0c2418"))
    return c.image()


def paint_harddrive() -> Image.Image:
    c = Canvas()
    X, Y = c.X, c.Y
    body = (np.abs(X - 56) < 21) & (np.abs(Y - 32) < 25)
    c.put(body, hexc("9aa2a8"))
    c.rgb[body & (X < 40)] = hexc("7a828a")
    c.rgb[body & (Y > 52)] = hexc("6a7278")
    ring = np.hypot(X - 56, Y - 25)
    c.rgb[body & (ring < 16)] = hexc("c6ccd0")
    c.rgb[body & (ring < 15) & (np.abs(((np.arctan2(Y - 25, X - 56) * 1.2) % 1) - .5) < .12)] = hexc("eef2f4")
    c.rgb[body & (ring < 4.5)] = hexc("5c646a")
    c.rgb[body & (ring < 2)] = hexc("d8dcdf")
    c.line([(71, 50), (66, 40), (58, 31)], hexc("4a5258"), 1.4, body)
    label = (np.abs(X - 52) < 13) & (np.abs(Y - 48) < 5)
    c.rgb[body & label] = hexc("f0ead4")
    for k, w in enumerate((9, 7)):
        c.rgb[body & (np.abs(Y - 46 - k * 3.2) < .6) & (X > 41) & (X < 41 + w * 2)] = hexc("5a5040")
    for x, y in ((37, 9), (75, 9), (37, 55), (75, 55)):
        c.disc(x, y, 1.6, hexc("3f464c"))
    rust = body & (noise(np.floor(X / 4), np.floor(Y / 4), 3) > .86)
    c.rgb[rust] = c.rgb[rust] * .45 + hexc("a05a28") * .55
    for x, y in ((40, 36), (43, 39), (70, 13)):
        c.disc(x, y, 2.4, hexc("d8d2c2"))
        c.disc(x, y, 1.0, hexc("8a8474"))
    c.outline(hexc("22282c"))
    return c.image()


THINGS = [("boot", paint_boot), ("hashboard", paint_hashboard), ("harddrive", paint_harddrive)]


# ---------------------------------------------------------------------------
# Tackle: rods for the shop, bait, the cooler, the bobber
# ---------------------------------------------------------------------------

RODS = [
    ("cane", "c9a052", "8a6428", "e6cd8c", "5f7a3a"),
    ("spinning", "2f6fb0", "1b3f68", "8cc0ea", "c4402c"),
    ("carbon", "2c3036", "121417", "39ff14", "ff7a1a"),
]


def paint_rod(spec) -> Image.Image:
    name, main, dark, light, trim = spec
    c = Canvas()
    m, d, l, t = hexc(main), hexc(dark), hexc(light), hexc(trim)
    butt, tip = np.array([10., 56.]), np.array([104., 7.])
    way = (tip - butt) / np.hypot(*(tip - butt))
    side = np.array([way[1], -way[0]])
    X, Y = c.X, c.Y
    along = (X - butt[0]) * way[0] + (Y - butt[1]) * way[1]
    off = (X - butt[0]) * side[0] + (Y - butt[1]) * side[1]
    total = float(np.hypot(*(tip - butt)))
    wide = 2.1 - 1.55 * np.clip(along / total, 0, 1)
    blank = (along > 0) & (along < total) & (np.abs(off) < wide)
    c.put(blank, m)
    c.rgb[blank & (off > wide * .25)] = l if name != "carbon" else hexc("5a626a")
    c.rgb[blank & (off < -wide * .35)] = d
    grip = (along > 0) & (along < 27) & (np.abs(off) < 2.9)
    if name == "cane":
        for k in range(3, 11):
            ring = blank & (np.abs(along - k * 10) < .9)
            c.rgb[ring] = d
        c.put(grip & (along < 24), hexc("6e4a2c"))
        c.rgb[grip & (along < 24) & ((along.astype(int) % 4) == 0)] = hexc("a87a4a")
        # The line is wound round two pegs: no reel on a cane pole.
        for k in (28, 40):
            q = butt + way * k
            c.line([tuple(q), tuple(q - side * 4)], d, .9)
        a, b = butt + way * 28 - side * 3, butt + way * 40 - side * 3
        for k in range(3):
            c.line([tuple(a - side * k), tuple(b - side * k)], hexc("eef2ea"), .45)
    else:
        c.put(grip, hexc("c89a62"))
        c.rgb[grip & (noise(np.floor(X), np.floor(Y), 5) > .82)] = hexc("a0743f")
        c.rgb[grip & (off > 1.2)] = hexc("e2bd88")
        c.rgb[grip & ((np.abs(along - 1) < 1.2) | (np.abs(along - 26) < 1.2))] = d
        q = butt + way * 19 - side * 8
        c.line([tuple(butt + way * 19), tuple(q)], hexc("4a5258"), 1.2)
        c.disc(q[0], q[1], 6.4, hexc("353c42"))
        c.disc(q[0], q[1], 5.0, t)
        c.disc(q[0], q[1], 3.2, hexc("eef2ea"))
        c.disc(q[0], q[1], 1.5, hexc("353c42"))
        c.line([tuple(q), (q[0] - 5, q[1] + 6)], hexc("aab2b8"), .9)
        c.disc(q[0] - 5.6, q[1] + 6.8, 1.8, hexc("1c2024"))
        for k in range(1, 6):
            g = butt + way * (30 + k * 14.0)
            r = 2.6 - k * .30
            c.disc(g[0] - side[0] * r, g[1] - side[1] * r, r, hexc("c6ccd0"))
            c.disc(g[0] - side[0] * r, g[1] - side[1] * r, max(r - .9, .4), hexc("20262a"))
            c.rgb[blank & (np.abs(along - 30 - k * 14.0) < 1.0)] = t
    if name == "carbon":
        c.rgb[blank & (np.abs(along - 34) < 2.2)] = l
        c.rgb[blank & (np.abs(along - 39) < 1.0)] = t
    c.outline(np.array([.05, .06, .07]))
    return c.image()


def paint_bait(kind) -> Image.Image:
    c = Canvas()
    X, Y = c.X, c.Y
    if kind == "worm":
        t = np.linspace(0, 1, 60)
        pts = [(22 + 66 * k, 33 + 11 * np.sin(k * 9.2) * (1 - .25 * k)) for k in t]
        c.line(pts, hexc("b0584e"), 4.0)
        body = c.a.copy()
        c.line([(x, y - 1.6) for x, y in pts], hexc("e08a7a"), 1.2, body)
        c.line([(x, y + 2.4) for x, y in pts], hexc("7e3a34"), 1.0, body)
        for k in range(3, 57, 3):
            x, y = pts[k]
            c.rgb[body & (np.abs(X - x) < .6) & (np.abs(Y - y) < 4)] *= .82
        for k in range(20, 27):
            x, y = pts[k]
            c.disc(x, y, 3.6, hexc("d99a86"), None, body)
        c.outline(hexc("3a1814"))
    elif kind == "lure":
        s = np.clip((X - 26) / 52, 0, 1)
        h = 9.5 * np.sin(np.clip(s * .92 + .06, 0, 1) * np.pi) ** .7
        body = (X > 26) & (X < 78) & (np.abs(Y - 30) < h)
        v = (Y - 30) / np.maximum(h, .5)
        c.put(body, hexc("d8dee2"))
        c.rgb[body & (v < -.15)] = hexc("2f9a5a")
        c.rgb[body & (v < -.62)] = hexc("1c6a3e")
        c.rgb[body & (np.abs(v + .30) < .10)] = hexc("a4f0b4")
        c.rgb[body & (v > .5)] = hexc("f08a2c")
        c.rgb[body & (v > -.1) & (v < .45) & (((X + Y).astype(int) % 4) == 0)] = hexc("9aa6ac")
        c.disc(35, 27, 3.4, hexc("f6f3c8"))
        c.disc(35, 27, 1.8, hexc("101414"))
        c.put(inside([(76, 30), (90, 21), (87, 30), (90, 39)], X, Y), hexc("2f9a5a"))
        c.put(inside([(29, 35), (20, 43), (24, 45), (34, 38)], X, Y), hexc("cfe6ea"))
        for x in (48, 74):
            c.line([(x, 39), (x, 45)], hexc("8a949a"), .8)
            for dx in (-4, 0, 4):
                c.line([(x, 45), (x + dx, 50), (x + dx * 1.7, 47)], hexc("b8c2c8"), .7)
        c.outline(hexc("12201a"))
    else:
        for x, y, r in ((44, 38, 12), (66, 40, 11), (56, 25, 11)):
            c.disc(x, y, r, hexc("d9b878"))
            ball = np.hypot(X - x, Y - y) <= r
            c.rgb[ball & (np.hypot(X - x + r * .3, Y - y + r * .35) < r * .55)] = hexc("f0d8a0")
            c.rgb[ball & (np.hypot(X - x + r * .25, Y - y + r * .3) > r * 1.05)] = hexc("b08a4c")
            c.rgb[ball & (noise(np.floor(X / 2), np.floor(Y / 2), r) > .90)] = hexc("8a6430")
            rim = ball & (np.hypot(X - x, Y - y) > r - 1)
            c.rgb[rim] = hexc("8a6430")
        c.outline(hexc("4a3214"))
    return c.image()


def paint_cooler() -> Image.Image:
    """The cooler you sit on, seen like everything else in the world: a
    little from above. One pixel is one world pixel."""
    c = Canvas()
    X, Y = c.X, c.Y
    box = (np.abs(X - 56) < 19) & (Y > 36) & (Y < 54)
    c.put(box, hexc("e8641e"))
    c.rgb[box & (X > 69)] = hexc("b8480f")
    c.rgb[box & (X < 41)] = hexc("ff8a3c")
    c.rgb[box & (Y > 50)] = hexc("a83f0c")
    c.rgb[box & (np.abs(Y - 45) < 1.6)] = hexc("fff0e0")
    lid = (np.abs(X - 56) < 20) & (Y > 26) & (Y <= 38)
    c.put(lid, hexc("f4f2ec"))
    c.rgb[lid & (Y > 34)] = hexc("cfccc2")
    c.rgb[lid & (Y < 28)] = hexc("ffffff")
    c.rgb[lid & (np.abs(X - 56) < 13) & (np.abs(Y - 31) < 1.6)] = hexc("dedbd2")
    c.put((np.abs(X - 56) < 3.5) & (Y > 35) & (Y < 41), hexc("4a5258"))
    for x in (36, 76):
        c.put((np.abs(X - x) < 1.6) & (Y > 38) & (Y < 46), hexc("d8d4c8"))
    c.outline(hexc("3a1a08"))
    return c.image()


def paint_bobber() -> Image.Image:
    c = Canvas()
    X, Y = c.X, c.Y
    ball = np.hypot(X - 56, Y - 34) <= 7.2
    c.put(ball, hexc("f6f4ee"))
    c.rgb[ball & (Y < 34)] = hexc("e8342a")
    c.rgb[ball & (np.abs(Y - 34) < .8)] = hexc("3a0f0c")
    c.rgb[ball & (X > 59.5) & (Y < 34)] = hexc("b4201a")
    c.rgb[ball & (X > 59.5) & (Y > 35)] = hexc("cfcac0")
    c.disc(53.5, 30.5, 1.5, hexc("ffd0c8"))
    c.put((np.abs(X - 56) < 1.1) & (Y > 22) & (Y < 27.5), hexc("ffb03a"))
    c.outline(hexc("2a0c0a"))
    return c.image()


TACKLE = [(r[0], lambda r=r: paint_rod(r)) for r in RODS] + [(k, lambda k=k: paint_bait(k)) for k in ("worm", "lure", "dough")] \
    + [("cooler", paint_cooler), ("bobber", paint_bobber)]


def atlas(cells) -> Image.Image:
    rows = (len(cells) + COLUMNS - 1) // COLUMNS
    out = Image.new("RGBA", (CELL[0] * COLUMNS, CELL[1] * rows))
    for k, cell in enumerate(cells):
        out.paste(cell, ((k % COLUMNS) * CELL[0], (k // COLUMNS) * CELL[1]))
    return out


def build() -> dict:
    return {
        "fish_atlas.png": atlas([paint(f) for f in FISH] + [fn() for _, fn in THINGS]),
        "tackle_atlas.png": atlas([fn() for _, fn in TACKLE]),
    }


def catch_ids() -> list:
    return [f["id"] for f in FISH] + [name for name, _ in THINGS]


def main() -> int:
    made = build()
    if "--check" in sys.argv:
        for name, image in made.items():
            old = Image.open(OUT / name).convert("RGBA")
            if old.size != image.size or np.any(np.asarray(old) != np.asarray(image)):
                print(f"{name} does not match its generator")
                return 1
        print("FISHING ART MATCHES")
        return 0
    OUT.mkdir(parents=True, exist_ok=True)
    for name, image in made.items():
        image.save(OUT / name, optimize=True)
        print(name, image.size)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
