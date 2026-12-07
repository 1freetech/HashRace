"""Hand-built pixel art for the Gas Turbine and Nuclear SMR campus modules.

Everything is drawn from primitives (no source images). Each module gets four
128x128 facings packed UP, DOWN / LEFT, RIGHT into a 256x256 atlas, all sitting
on one shared ground line (y=122) so turning never makes the unit hop.

Style follows the campus energy art: 1px dark outline, top-left light,
3-4 step material ramps, hazard-striped skids and small glowing accents.

    python tools/draw_energy_modules.py Godot/art/energy
"""
import sys
from PIL import Image

OUT = sys.argv[1] if len(sys.argv) > 1 else "."
S = 128
GROUND = 122

# ---------------------------------------------------------------- palette
INK = (18, 20, 26, 255)
STEEL = [(44, 49, 58), (66, 73, 85), (96, 104, 117), (134, 143, 156), (178, 186, 197), (222, 228, 235)]
WHITE = [(118, 126, 138), (160, 168, 180), (198, 205, 214), (226, 231, 237), (246, 248, 251)]
DARK = [(26, 29, 35), (38, 42, 50), (54, 59, 69), (74, 80, 92)]
ORANGE = [(150, 62, 22), (214, 104, 30), (250, 156, 52), (255, 214, 120)]
YELLOW = [(176, 128, 16), (236, 186, 32), (255, 224, 92)]
CYAN = [(18, 84, 110), (32, 160, 196), (96, 226, 250), (210, 250, 255)]
BLUE = [(26, 52, 108), (40, 86, 170), (70, 130, 220), (140, 186, 245)]
RED = [(120, 24, 28), (196, 44, 44), (250, 96, 86)]
GREEN = [(30, 110, 60), (60, 200, 110), (170, 255, 190)]


def c(rgb):
    return rgb if len(rgb) == 4 else (*rgb, 255)


class Canvas:
    def __init__(self):
        self.img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        self.px = self.img.load()

    def put(self, x, y, col):
        if 0 <= x < S and 0 <= y < S:
            self.px[x, y] = c(col)

    def rect(self, x0, y0, x1, y1, col):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.put(x, y, col)

    def hline(self, x0, x1, y, col):
        self.rect(x0, y, x1, y, col)

    def vline(self, x, y0, y1, col):
        self.rect(x, y0, x, y1, col)

    def box(self, x0, y0, x1, y1, ramp, top=0):
        """Lit box: outline, front face, highlight top/left edges, shade right/bottom.
        top>0 draws a lighter roof band of that height above the face."""
        self.rect(x0, y0, x1, y1, INK)
        if top:
            self.rect(x0 + 1, y0 + 1, x1 - 1, y0 + top, ramp[-1] if len(ramp) > 4 else ramp[-1])
            self.hline(x0 + 1, x1 - 1, y0 + top, ramp[-3])
            y0 += top
        self.rect(x0 + 1, y0 + 1, x1 - 1, y1 - 1, ramp[2])
        self.vline(x0 + 1, y0 + 1, y1 - 1, ramp[3])
        self.hline(x0 + 1, x1 - 1, y0 + 1, ramp[3])
        self.vline(x1 - 1, y0 + 2, y1 - 1, ramp[1])
        self.hline(x0 + 2, x1 - 1, y1 - 1, ramp[1])

    def vcyl(self, x0, y0, x1, y1, ramp):
        """Vertical cylinder shaded across x (light from left)."""
        self.rect(x0, y0, x1, y1, INK)
        w = x1 - x0 - 1
        for i, x in enumerate(range(x0 + 1, x1)):
            t = i / max(1, w - 1)
            idx = [3, 4, 4, 3, 2, 2, 2, 1, 1, 0][min(9, int(t * 10))]
            self.vline(x, y0 + 1, y1 - 1, ramp[min(idx, len(ramp) - 1)])

    def hcyl(self, x0, y0, x1, y1, ramp):
        """Horizontal cylinder shaded across y (light from top)."""
        self.rect(x0, y0, x1, y1, INK)
        h = y1 - y0 - 1
        for i, y in enumerate(range(y0 + 1, y1)):
            t = i / max(1, h - 1)
            idx = [3, 4, 4, 3, 2, 2, 2, 1, 1, 0][min(9, int(t * 10))]
            self.hline(x0 + 1, x1 - 1, y, ramp[min(idx, len(ramp) - 1)])

    def disc(self, cx, cy, r, col, outline=True):
        for y in range(cy - r - 1, cy + r + 2):
            for x in range(cx - r - 1, cx + r + 2):
                d = (x - cx) ** 2 + (y - cy) ** 2
                if d <= r * r:
                    self.put(x, y, col)
                elif outline and d <= (r + 1) ** 2:
                    self.put(x, y, INK)

    def ring(self, cx, cy, r, col):
        for y in range(cy - r - 1, cy + r + 2):
            for x in range(cx - r - 1, cx + r + 2):
                d = ((x - cx) ** 2 + (y - cy) ** 2) ** 0.5
                if abs(d - r) < 0.6:
                    self.put(x, y, col)

    def dome(self, cx, base_y, rx, ry, ramp):
        """Half-ellipse dome lit from top-left."""
        for y in range(base_y - ry - 1, base_y + 1):
            for x in range(cx - rx - 1, cx + rx + 2):
                nx, ny = (x - cx) / rx, (y - base_y) / ry
                d = nx * nx + ny * ny
                if d <= 1.0:
                    light = -0.6 * nx - 0.8 * ny
                    idx = 1 + int((light + 0.2) * 2.4)
                    self.put(x, y, ramp[max(0, min(len(ramp) - 1, idx))])
                elif d <= 1.0 + 2.6 / min(rx, ry):
                    self.put(x, y, INK)

    def hazard(self, x0, y0, x1, y1):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.put(x, y, YELLOW[1] if ((x + y) // 3) % 2 == 0 else DARK[0])

    def grille(self, x0, y0, x1, y1, step=2):
        self.rect(x0, y0, x1, y1, DARK[0])
        for y in range(y0 + 1, y1, step):
            self.hline(x0 + 1, x1 - 1, y, DARK[3])

    def led(self, x, y, ramp):
        self.put(x, y, ramp[-1])
        self.put(x + 1, y, ramp[-2])

    def screen(self, x0, y0, x1, y1):
        self.rect(x0, y0, x1, y1, INK)
        self.rect(x0 + 1, y0 + 1, x1 - 1, y1 - 1, CYAN[0])
        for i, x in enumerate(range(x0 + 2, x1 - 1, 2)):
            h = [2, 4, 3, 5, 4, 6, 5][i % 7]
            self.vline(x, max(y0 + 1, y1 - 1 - h), y1 - 2, CYAN[2])
        self.put(x0 + 1, y0 + 1, CYAN[3])

    def skid(self, x0, x1, y_top=110):
        """Shared equipment skid ending on the ground line."""
        self.rect(x0, y_top, x1, GROUND, INK)
        self.rect(x0 + 1, y_top + 1, x1 - 1, y_top + 3, STEEL[3])
        self.hline(x0 + 1, x1 - 1, y_top + 1, STEEL[4])
        self.hazard(x0 + 2, y_top + 5, x1 - 2, y_top + 8)
        self.hline(x0 + 1, x1 - 1, y_top + 4, DARK[1])
        self.rect(x0 + 1, y_top + 9, x1 - 1, GROUND - 1, DARK[2])
        for fx in (x0 + 3, x1 - 9):
            self.rect(fx, GROUND - 2, fx + 6, GROUND, INK)
            self.hline(fx + 1, fx + 5, GROUND - 1, STEEL[1])

    def warn(self, cx, cy, symbol="bolt"):
        # small yellow warning diamond with a dark glyph
        for dy in range(-4, 5):
            w = 4 - abs(dy)
            self.hline(cx - w, cx + w, cy + dy, YELLOW[1])
        self.put(cx, cy - 4, YELLOW[2])
        if symbol == "bolt":
            self.put(cx, cy - 2, INK); self.put(cx - 1, cy - 1, INK); self.put(cx, cy, INK)
            self.put(cx + 1, cy, INK); self.put(cx, cy + 1, INK); self.put(cx, cy + 2, INK)
        else:  # trefoil-ish radiation mark
            self.put(cx, cy, INK)
            for px, py in ((cx - 1, cy - 2), (cx, cy - 2), (cx + 1, cy - 2), (cx - 2, cy + 1), (cx - 1, cy + 2),
                           (cx + 2, cy + 1), (cx + 1, cy + 2)):
                self.put(px, py, INK)


def mirror(img):
    return img.transpose(Image.FLIP_LEFT_RIGHT)


# ================================================================ GAS TURBINE
def turbine_side():
    k = Canvas()
    k.skid(6, 121)
    # air filter house (left)
    k.box(8, 44, 38, 110, STEEL, top=5)
    for y in range(54, 104, 4):
        k.rect(11, y, 35, y + 2, DARK[1])
        k.hline(11, 35, y, STEEL[1])
    k.rect(12, 52, 34, 52, STEEL[4])
    # duct from filter into the turbine
    k.box(36, 66, 46, 92, STEEL)
    # main turbine enclosure: horizontal cylinder with seam rings
    k.hcyl(44, 58, 98, 108, STEEL)
    for x in (56, 70, 84):
        k.vline(x, 59, 107, STEEL[1])
        k.vline(x + 1, 59, 107, STEEL[4])
    # access door + warning
    k.rect(59, 76, 67, 100, INK)
    k.rect(60, 77, 66, 99, STEEL[2])
    k.vline(60, 77, 99, STEEL[3])
    k.put(65, 88, YELLOW[2])
    k.warn(77, 70)
    # orange band (hot section)
    k.rect(86, 60, 97, 106, ORANGE[1])
    k.vline(86, 60, 106, ORANGE[2])
    k.vline(97, 60, 106, ORANGE[0])
    k.hline(86, 97, 60, ORANGE[3])
    for y in range(64, 104, 6):
        k.hline(88, 95, y, ORANGE[0])
    # exhaust stack (right)
    k.vcyl(98, 12, 116, 110, STEEL)
    k.rect(96, 10, 118, 15, INK)
    k.rect(97, 11, 117, 14, STEEL[4])
    k.hline(97, 117, 11, STEEL[5])
    for y in (36, 64, 90):
        k.rect(98, y, 116, y + 2, DARK[2])
        k.hline(99, 115, y, STEEL[1])
    k.rect(100, 16, 114, 18, ORANGE[2])
    k.hline(101, 113, 16, ORANGE[3])
    # control cabinet in front
    k.box(20, 88, 40, 110, DARK)
    k.screen(23, 91, 37, 99)
    k.led(24, 103, GREEN); k.led(28, 103, YELLOW); k.led(32, 103, RED)
    # fuel line
    k.hline(46, 98, 106, INK)
    k.hline(46, 98, 107, YELLOW[0])
    return k.img


def turbine_front():
    k = Canvas()
    k.skid(10, 117)
    # exhaust stack behind, right
    k.vcyl(86, 8, 104, 70, STEEL)
    k.rect(84, 6, 106, 11, INK)
    k.rect(85, 7, 105, 10, STEEL[4])
    k.rect(88, 12, 102, 14, ORANGE[2])
    for y in (30, 50):
        k.rect(86, y, 104, y + 2, DARK[2])
    # enclosure box
    k.box(18, 34, 110, 110, STEEL, top=8)
    k.hline(19, 109, 42, STEEL[1])
    # big round intake with fan blades
    cx, cy, r = 60, 76, 26
    k.disc(cx, cy, r + 3, STEEL[1])
    k.disc(cx, cy, r, DARK[0])
    k.ring(cx, cy, r + 1, STEEL[4])
    k.ring(cx, cy, r - 1, DARK[2])
    import math
    for b in range(14):
        a = b * math.tau / 14
        for t in range(6, r - 2):
            x = cx + math.cos(a + t * 0.05) * t
            y = cy + math.sin(a + t * 0.05) * t
            k.put(round(x), round(y), STEEL[2] if t % 3 else STEEL[3])
    k.disc(cx, cy, 6, STEEL[3])
    k.disc(cx, cy, 3, CYAN[2], outline=False)
    k.put(cx - 1, cy - 1, CYAN[3])
    # side cabinets
    k.box(20, 48, 32, 106, DARK)
    k.screen(22, 52, 30, 60)
    k.led(23, 66, GREEN); k.led(23, 70, YELLOW)
    k.grille(22, 76, 30, 102)
    k.box(90, 50, 106, 106, DARK)
    k.grille(92, 54, 104, 84)
    k.led(93, 90, CYAN); k.led(97, 90, CYAN); k.led(101, 90, RED)
    k.warn(98, 98)
    return k.img


def turbine_back():
    k = Canvas()
    k.skid(10, 117)
    k.box(18, 40, 110, 110, STEEL, top=8)
    k.hline(19, 109, 48, STEEL[1])
    # exhaust diffuser + central stack
    k.box(40, 56, 80, 104, DARK)
    k.grille(44, 60, 76, 100, 3)
    k.vcyl(50, 6, 70, 56, STEEL)
    k.rect(48, 4, 72, 9, INK)
    k.rect(49, 5, 71, 8, STEEL[4])
    k.rect(52, 10, 68, 12, ORANGE[2])
    k.hline(53, 67, 10, ORANGE[3])
    for y in (24, 40):
        k.rect(50, y, 70, y + 2, DARK[2])
    # hot section bands either side
    for x0 in (22, 84):
        k.rect(x0, 56, x0 + 22, 104, INK)
        k.rect(x0 + 1, 57, x0 + 21, 103, ORANGE[1])
        k.hline(x0 + 1, x0 + 21, 57, ORANGE[3])
        k.vline(x0 + 21, 58, 103, ORANGE[0])
        for y in range(62, 102, 5):
            k.hline(x0 + 3, x0 + 19, y, ORANGE[0])
    k.warn(64, 108 - 4)
    return k.img


# ================================================================ NUCLEAR SMR
def smr_front():
    k = Canvas()
    k.skid(4, 123, y_top=108)
    # side auxiliary modules
    for x0, x1 in ((6, 34), (94, 122)):
        k.box(x0, 52, x1, 108, WHITE, top=5)
        k.rect(x0 + 4, 64, x1 - 4, 70, INK)
        k.rect(x0 + 5, 65, x1 - 5, 69, CYAN[1])
        k.hline(x0 + 5, x1 - 5, 65, CYAN[3])
        k.grille(x0 + 4, 76, x1 - 4, 96)
        k.led(x0 + 5, 100, GREEN); k.led(x0 + 9, 100, CYAN)
    # reactor building base
    k.box(26, 62, 102, 108, WHITE, top=6)
    k.rect(27, 74, 101, 79, BLUE[1])
    k.hline(27, 101, 74, BLUE[3])
    k.hline(27, 101, 79, BLUE[0])
    # containment dome
    k.dome(64, 62, 34, 40, WHITE)
    k.rect(32, 60, 96, 63, INK)
    k.rect(33, 61, 95, 62, BLUE[2])
    for x in (46, 64, 82):
        top = 62 - int(40 * (1 - ((x - 64) / 34) ** 2) ** 0.5)
        k.vline(x, top + 4, 59, WHITE[0])
    for x in range(34, 95):
        y = 62 - int(40 * 0.55)
        if abs(x - 64) < 34 * (1 - 0.55 ** 2) ** 0.5 - 1:
            k.put(x, y, WHITE[0])
    k.disc(64, 26, 4, STEEL[2])
    k.put(63, 25, STEEL[4])
    k.put(64, 21, RED[2]); k.put(64, 20, RED[1])
    # entry airlock with radiation sign
    k.box(54, 84, 74, 108, STEEL)
    k.rect(57, 90, 71, 106, DARK[1])
    k.vline(64, 90, 106, INK)
    k.warn(64, 84 - 0, "rad")
    # coolant pipes glowing
    for x in (36, 90):
        k.rect(x, 82, x + 3, 106, INK)
        k.rect(x + 1, 83, x + 2, 105, CYAN[1])
        k.vline(x + 1, 83, 105, CYAN[2])
    return k.img


def smr_side():
    k = Canvas()
    k.skid(4, 123, y_top=108)
    # turbine hall (long low block, right)
    k.box(58, 56, 122, 108, WHITE, top=6)
    for x in range(64, 118, 8):
        k.rect(x, 70, x + 4, 76, INK)
        k.rect(x + 1, 71, x + 3, 75, CYAN[1])
        k.put(x + 1, 71, CYAN[3])
    k.rect(59, 82, 121, 85, BLUE[1])
    k.hline(59, 121, 82, BLUE[3])
    k.grille(66, 90, 116, 104)
    # vent stack
    k.vcyl(106, 18, 116, 58, WHITE)
    k.rect(104, 16, 118, 20, INK)
    k.rect(105, 17, 117, 19, STEEL[3])
    k.put(111, 14, RED[2])
    # reactor drum + dome (left)
    k.box(6, 64, 62, 108, WHITE, top=6)
    k.rect(7, 76, 61, 80, BLUE[1])
    k.hline(7, 61, 76, BLUE[3])
    k.dome(34, 64, 27, 36, WHITE)
    for x in (22, 34, 46):
        top = 64 - int(36 * (1 - ((x - 34) / 27) ** 2) ** 0.5)
        k.vline(x, top + 4, 61, WHITE[0])
    k.rect(8, 62, 60, 65, INK)
    k.rect(9, 63, 59, 64, BLUE[2])
    k.disc(34, 32, 3, STEEL[2])
    k.put(34, 27, RED[2])
    k.warn(34, 92, "rad")
    # pipe bridge between reactor and hall
    k.rect(50, 86, 66, 90, INK)
    k.rect(51, 87, 65, 89, CYAN[1])
    k.hline(51, 65, 87, CYAN[2])
    k.led(12, 100, GREEN); k.led(16, 100, CYAN)
    return k.img


def smr_back():
    k = Canvas()
    k.skid(4, 123, y_top=108)
    # dry cooling banks across the back
    k.box(6, 60, 122, 108, WHITE, top=6)
    for x0 in range(10, 118, 27):
        k.rect(x0, 72, x0 + 22, 102, INK)
        k.rect(x0 + 1, 73, x0 + 21, 101, DARK[1])
        cx, cy = x0 + 11, 87
        k.ring(cx, cy, 9, STEEL[3])
        k.ring(cx, cy, 8, STEEL[1])
        k.vline(cx, cy - 7, cy + 7, STEEL[2]); k.hline(cx - 7, cx + 7, cy, STEEL[2])
        k.put(cx, cy, CYAN[2])
    k.rect(7, 66, 121, 68, BLUE[1])
    k.hline(7, 121, 66, BLUE[3])
    # dome peeking over the cooler row
    k.dome(64, 60, 32, 36, WHITE)
    for x in (48, 64, 80):
        top = 60 - int(36 * (1 - ((x - 64) / 32) ** 2) ** 0.5)
        k.vline(x, top + 4, 57, WHITE[0])
    k.rect(30, 58, 98, 61, INK)
    k.rect(31, 59, 97, 60, BLUE[2])
    k.disc(64, 28, 4, STEEL[2])
    k.put(64, 22, RED[2])
    return k.img


def atlas(up, down, left, right, name):
    out = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    for i, frame in enumerate((up, down, left, right)):
        assert frame.getbbox()[3] == GROUND + 1, (name, i, frame.getbbox())
        out.alpha_composite(frame, ((i % 2) * 128, (i >> 1) * 128))
    out.save(f"{OUT}/{name}_atlas.png", optimize=True)
    print(name, out.size)


if __name__ == "__main__":
    side = turbine_side()
    atlas(turbine_back(), turbine_front(), side, mirror(side), "gas_turbine")
    side = smr_side()
    atlas(smr_back(), smr_front(), side, mirror(side), "nuclear_smr")
