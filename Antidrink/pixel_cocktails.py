"""Draws a 24x24 pixel-art icon for every cocktail and drink and writes them as PNGs (scaled 8x).

Each icon = glass shape + liquid colour(s) + ice + garnish. Standard library only.
Usage: python3 -I pixel_cocktails.py <out-dir> [preview.png]
"""
import os
import struct
import sys
import zlib

N = 24
SCALE = 8


def hexc(h, a=255):
    h = h.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


GLASS = hexc('#CFE6F2')
GLASS_SHADE = hexc('#8FB3C7')
SHINE = hexc('#FFFFFF', 200)
ICE = hexc('#EAF7FF', 170)
ICE_EDGE = hexc('#FFFFFF', 220)
GREEN = hexc('#6BCB3B')
GREEN_D = hexc('#2E8B2E')
LIME_IN = hexc('#C8F07A')
ORANGE = hexc('#FF9A1F')
ORANGE_IN = hexc('#FFD27A')
LEMON = hexc('#FFE14D')
LEMON_IN = hexc('#FFF4B0')
RED = hexc('#E0252E')
STEM = hexc('#6B3A1F')
PINK = hexc('#FF5DA2')
WHITE = hexc('#FFFFFF')
BEAN = hexc('#3A1F12')
COPPER = hexc('#C8743A')
COPPER_D = hexc('#8E4A22')
COPPER_L = hexc('#F0A66A')
OLIVE = hexc('#7FA63A')


class Canvas:
    def __init__(self):
        self.px = [[(0, 0, 0, 0)] * N for _ in range(N)]

    def set(self, x, y, c):
        if 0 <= x < N and 0 <= y < N:
            self.px[y][x] = c

    def get(self, x, y):
        return self.px[y][x]

    def hline(self, x0, x1, y, c):
        for x in range(x0, x1 + 1):
            self.set(x, y, c)

    def vline(self, x, y0, y1, c):
        for y in range(y0, y1 + 1):
            self.set(x, y, c)

    def rect(self, x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            self.hline(x0, x1, y, c)

    def disc(self, cx, cy, r, c):
        for y in range(cy - r, cy + r + 1):
            for x in range(cx - r, cx + r + 1):
                if (x - cx) ** 2 + (y - cy) ** 2 <= r * r + r * 0.6:
                    self.set(x, y, c)

    def png(self, path, scale=SCALE):
        w = h = N * scale
        raw = bytearray()
        for y in range(h):
            raw.append(0)
            row = self.px[y // scale]
            for x in range(w):
                raw.extend(bytes(row[x // scale]))
        write_png(path, w, h, raw)


def write_png(path, w, h, raw):
    def chunk(tag, data):
        c = struct.pack('>I', len(data)) + tag + data
        return c + struct.pack('>I', zlib.crc32(tag + data) & 0xFFFFFFFF)
    data = b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 6, 0, 0, 0))
    data += chunk(b'IDAT', zlib.compress(bytes(raw), 9)) + chunk(b'IEND', b'')
    with open(path, 'wb') as f:
        f.write(data)


# ---------------------------------------------------------------- glasses
# Each glass draws its outline and returns the inside as a list of (y, x0, x1) rows, top to bottom.

def glass_highball(cv):
    for y in range(4, 22):
        cv.set(7, y, GLASS)
        cv.set(16, y, GLASS)
    cv.hline(7, 16, 21, GLASS)
    cv.hline(8, 15, 20, GLASS_SHADE)
    return [(y, 8, 15) for y in range(4, 20)]


def glass_rocks(cv):
    for y in range(10, 22):
        cv.set(5, y, GLASS)
        cv.set(18, y, GLASS)
    cv.hline(5, 18, 21, GLASS)
    cv.hline(6, 17, 20, GLASS_SHADE)
    return [(y, 6, 17) for y in range(10, 20)]


def glass_martini(cv):
    rows = []
    for i, y in enumerate(range(5, 13)):
        x0, x1 = 3 + i, 20 - i
        cv.set(x0, y, GLASS)
        cv.set(x1, y, GLASS)
        rows.append((y, x0 + 1, x1 - 1))
    cv.hline(10, 13, 13, GLASS)
    cv.vline(11, 13, 19, GLASS)
    cv.vline(12, 13, 19, GLASS_SHADE)
    cv.hline(7, 16, 20, GLASS)
    cv.hline(8, 15, 21, GLASS_SHADE)
    return rows


def glass_coupe(cv):
    shape = [(7, 4, 19), (8, 4, 19), (9, 5, 18), (10, 6, 17), (11, 8, 15)]
    rows = []
    for y, x0, x1 in shape:
        cv.set(x0, y, GLASS)
        cv.set(x1, y, GLASS)
        rows.append((y, x0 + 1, x1 - 1))
    cv.hline(9, 14, 12, GLASS)
    cv.vline(11, 12, 19, GLASS)
    cv.vline(12, 12, 19, GLASS_SHADE)
    cv.hline(7, 16, 20, GLASS)
    cv.hline(8, 15, 21, GLASS_SHADE)
    return rows


def glass_margarita(cv):
    shape = [(6, 2, 21), (7, 2, 21), (8, 4, 19), (9, 8, 15), (10, 9, 14), (11, 10, 13)]
    rows = []
    for y, x0, x1 in shape:
        cv.set(x0, y, GLASS)
        cv.set(x1, y, GLASS)
        rows.append((y, x0 + 1, x1 - 1))
    cv.hline(10, 13, 12, GLASS)
    cv.vline(11, 12, 19, GLASS)
    cv.vline(12, 12, 19, GLASS_SHADE)
    cv.hline(7, 16, 20, GLASS)
    cv.hline(8, 15, 21, GLASS_SHADE)
    return rows


def glass_wine(cv):
    shape = [(3, 7, 16), (4, 6, 17), (5, 5, 18), (6, 5, 18), (7, 5, 18), (8, 5, 18),
             (9, 5, 18), (10, 6, 17), (11, 7, 16), (12, 9, 14)]
    rows = []
    for y, x0, x1 in shape:
        cv.set(x0, y, GLASS)
        cv.set(x1, y, GLASS)
        rows.append((y, x0 + 1, x1 - 1))
    cv.hline(10, 13, 13, GLASS)
    cv.vline(11, 13, 19, GLASS)
    cv.vline(12, 13, 19, GLASS_SHADE)
    cv.hline(7, 16, 20, GLASS)
    cv.hline(8, 15, 21, GLASS_SHADE)
    return rows


def glass_hurricane(cv):
    widths = {3: (7, 16), 4: (7, 16), 5: (6, 17), 6: (6, 17), 7: (6, 17), 8: (7, 16), 9: (8, 15),
              10: (8, 15), 11: (8, 15), 12: (7, 16), 13: (6, 17), 14: (6, 17), 15: (6, 17), 16: (7, 16),
              17: (8, 15)}
    rows = []
    for y, (x0, x1) in widths.items():
        cv.set(x0, y, GLASS)
        cv.set(x1, y, GLASS)
        rows.append((y, x0 + 1, x1 - 1))
    cv.hline(9, 14, 18, GLASS)
    cv.vline(11, 18, 20, GLASS)
    cv.vline(12, 18, 20, GLASS_SHADE)
    cv.hline(7, 16, 21, GLASS)
    return rows


def glass_shot(cv):
    for y in range(8, 22):
        cv.set(7, y, GLASS)
        cv.set(16, y, GLASS)
    cv.hline(7, 16, 21, GLASS)
    cv.hline(8, 15, 20, GLASS_SHADE)
    cv.hline(8, 15, 19, GLASS_SHADE)
    return [(y, 8, 15) for y in range(8, 19)]


def glass_mug(cv):
    cv.rect(5, 7, 16, 21, COPPER)
    cv.hline(5, 16, 7, COPPER_L)
    cv.vline(6, 8, 20, COPPER_L)
    cv.vline(15, 8, 20, COPPER_D)
    cv.hline(5, 16, 21, COPPER_D)
    # handle
    cv.hline(17, 19, 10, COPPER_D)
    cv.vline(19, 10, 17, COPPER_D)
    cv.hline(17, 19, 17, COPPER_D)
    return []


GLASSES = {
    'highball': glass_highball, 'rocks': glass_rocks, 'martini': glass_martini, 'coupe': glass_coupe,
    'margarita': glass_margarita, 'wine': glass_wine, 'hurricane': glass_hurricane, 'shot': glass_shot,
    'mug': glass_mug,
}


# ---------------------------------------------------------------- liquids & extras

def fill(cv, rows, top_ratio, colors):
    """Fills the inside from a level (0 = full, 1 = empty) with colour bands from bottom to top."""
    if not rows:
        return []
    start = int(round(len(rows) * top_ratio))
    filled = rows[start:]
    n = len(filled)
    for i, (y, x0, x1) in enumerate(filled):
        band = min(int((n - 1 - i) * len(colors) / max(n, 1)), len(colors) - 1)
        cv.hline(x0, x1, y, colors[band])
    return filled


def foam(cv, filled, color, thickness=2):
    for (y, x0, x1) in filled[:thickness]:
        cv.hline(x0, x1, y, color)


def ice(cv, filled, cubes):
    # Ice: a light outline with the drink showing through, not a solid block.
    for (dx, dy) in cubes:
        if dy + 2 >= len(filled):
            continue
        y, x0, _ = filled[dy]
        x = x0 + dx
        edge = hexc('#FFFFFF', 150)
        cv.hline(x, x + 2, y, edge)
        cv.vline(x, y, y + 2, edge)
        cv.set(x + 2, y + 2, hexc('#FFFFFF', 90))


def bubbles(cv, filled):
    for i, (y, x0, x1) in enumerate(filled):
        if i % 2 == 0 and x1 - x0 > 3:
            cv.set(x0 + 2 + (i * 5) % (x1 - x0 - 3), y, hexc('#FFFFFF', 170))


def shine(cv, rows):
    for (y, x0, x1) in rows[1:len(rows) // 2]:
        cv.set(x0, y, SHINE)


def wheel(cv, cx, cy, rim, inner):
    # A citrus wheel: coloured peel, light flesh, a few segment lines from the middle.
    cv.disc(cx, cy, 3, rim)
    cv.disc(cx, cy, 2, inner)
    seg = tuple(max(0, v - 40) if i < 3 else v for i, v in enumerate(rim))
    cv.set(cx, cy, seg)
    for dx, dy in ((0, -1), (1, 1), (-1, 1)):
        cv.set(cx + dx, cy + dy, seg)


def wedge(cv, x, y, rim, inner):
    # A quarter slice sitting on the rim.
    for i in range(4):
        cv.hline(x - i, x + i, y + i, rim)
        if i > 0:
            cv.hline(x - i + 1, x + i - 1, y + i - 1, inner)


def mint(cv, x, y):
    for dx, dy, c in ((0, 0, GREEN), (1, -1, GREEN_D), (-1, -1, GREEN), (2, -2, GREEN), (0, -2, GREEN_D),
                      (-2, -2, GREEN_D), (1, -3, GREEN), (-1, -3, GREEN_D)):
        cv.set(x + dx, y + dy, c)


def cherry(cv, x, y):
    cv.rect(x, y, x + 1, y + 1, RED)
    cv.set(x, y, hexc('#FF8080'))
    cv.set(x + 1, y - 1, STEM)
    cv.set(x + 2, y - 2, STEM)


def straw(cv, x, top, bottom, color):
    for i, y in enumerate(range(top, bottom + 1)):
        cv.set(x + (i // 4), y, color)


def umbrella(cv, x, y):
    cv.hline(x - 3, x + 3, y, PINK)
    cv.hline(x - 2, x + 2, y - 1, PINK)
    cv.hline(x - 1, x + 1, y - 2, hexc('#FFB0D0'))
    cv.vline(x, y + 1, y + 4, STEM)


def salt_rim(cv, rows):
    y, x0, x1 = rows[0]
    for x in range(x0 - 1, x1 + 2):
        if x % 2 == 0:
            cv.set(x, y - 1, WHITE)


def beans(cv, filled):
    y, x0, x1 = filled[0]
    mid = (x0 + x1) // 2
    for x in (mid - 3, mid, mid + 3):
        cv.set(x, y, BEAN)
        cv.set(x + 1, y, BEAN)


def olive_pick(cv, x, top, y_olive):
    straw(cv, x, top, y_olive, hexc('#D9C9A0'))
    cv.rect(x + 1, y_olive, x + 2, y_olive + 1, OLIVE)
    cv.set(x + 1, y_olive, hexc('#B8D86A'))


def celery(cv, x, top, bottom):
    for i, y in enumerate(range(top, bottom + 1)):
        cv.set(x + i // 5, y, GREEN)
        cv.set(x + 1 + i // 5, y, GREEN_D)
    mint(cv, x + 1, top)


def chunks(cv, filled, color):
    for i, (y, x0, x1) in enumerate(filled):
        if i % 2 == 1:
            cv.set(x0 + 1 + (i * 3) % max(x1 - x0 - 2, 1), y, color)


# ---------------------------------------------------------------- the cocktails

def draw(name):
    cv = Canvas()
    if name == 'mojito':
        rows = glass_highball(cv); f = fill(cv, rows, 0.2, [hexc('#E9F7C9', 230)])
        chunks(cv, f, GREEN_D); ice(cv, f, [(1, 1), (4, 4), (1, 7)])
        mint(cv, 10, 6); wedge(cv, 15, 3, GREEN, LIME_IN); straw(cv, 12, 0, 12, GREEN_D)
    elif name == 'aperol-spritz':
        rows = glass_wine(cv); f = fill(cv, rows, 0.3, [hexc('#E8501A'), hexc('#FF7A1A')])
        bubbles(cv, f); ice(cv, f, [(1, 1), (8, 3)]); wheel(cv, 17, 4, ORANGE, ORANGE_IN)
    elif name == 'hugo':
        rows = glass_wine(cv); f = fill(cv, rows, 0.25, [hexc('#EEF3B8', 230)])
        ice(cv, f, [(2, 1), (7, 3)]); mint(cv, 11, 5); wheel(cv, 15, 9, GREEN, LIME_IN)
    elif name == 'gin-tonic':
        rows = glass_highball(cv); f = fill(cv, rows, 0.2, [hexc('#DDEFF7', 210)])
        ice(cv, f, [(1, 1), (4, 4), (1, 8), (4, 11)]); wheel(cv, 16, 4, GREEN, LIME_IN)
    elif name == 'cuba-libre':
        rows = glass_highball(cv); f = fill(cv, rows, 0.2, [hexc('#4A2412')])
        ice(cv, f, [(1, 1), (4, 4), (1, 8)]); wedge(cv, 15, 3, GREEN, LIME_IN); straw(cv, 11, 0, 10, RED)
    elif name == 'whisky-cola':
        rows = glass_rocks(cv); f = fill(cv, rows, 0.2, [hexc('#5A2E14')])
        ice(cv, f, [(1, 0), (6, 2), (3, 5)])
    elif name == 'vodka-juice':
        rows = glass_highball(cv); f = fill(cv, rows, 0.2, [hexc('#FFB429')])
        ice(cv, f, [(1, 1), (4, 5)]); wheel(cv, 16, 4, ORANGE, ORANGE_IN); straw(cv, 10, 0, 10, WHITE)
    elif name == 'margarita':
        rows = glass_margarita(cv); fill(cv, rows, 0.15, [hexc('#D9F07A')])
        salt_rim(cv, rows); wedge(cv, 19, 3, GREEN, LIME_IN)
    elif name == 'cosmopolitan':
        rows = glass_martini(cv); fill(cv, rows, 0.12, [hexc('#E8456B')])
        cv.hline(15, 19, 3, ORANGE); cv.set(19, 4, ORANGE); cv.set(15, 4, ORANGE)
    elif name == 'martini':
        rows = glass_martini(cv); fill(cv, rows, 0.12, [hexc('#E6EDEF', 220)])
        olive_pick(cv, 14, 1, 7)
    elif name == 'espresso-martini':
        rows = glass_martini(cv); f = fill(cv, rows, 0.12, [hexc('#2E1A10')])
        foam(cv, f, hexc('#C9A178'), 2); beans(cv, f)
    elif name == 'daiquiri':
        rows = glass_coupe(cv); fill(cv, rows, 0.0, [hexc('#F3F0D2', 230)])
        wheel(cv, 18, 6, GREEN, LIME_IN)
    elif name == 'manhattan':
        rows = glass_coupe(cv); fill(cv, rows, 0.0, [hexc('#8E2A1A')])
        cherry(cv, 11, 8)
    elif name == 'old-fashioned':
        rows = glass_rocks(cv); f = fill(cv, rows, 0.25, [hexc('#C8761E')])
        cv.rect(8, f[0][0] + 1, 13, f[0][0] + 5, ICE); cv.hline(8, 13, f[0][0] + 1, ICE_EDGE)
        cv.hline(14, 17, f[0][0], ORANGE); cherry(cv, 15, f[0][0] + 3)
    elif name == 'negroni':
        rows = glass_rocks(cv); f = fill(cv, rows, 0.2, [hexc('#C8102E')])
        ice(cv, f, [(1, 0), (6, 2)]); wheel(cv, 15, 13, ORANGE, ORANGE_IN)
    elif name == 'whiskey-sour':
        rows = glass_rocks(cv); f = fill(cv, rows, 0.2, [hexc('#E3A23B')])
        foam(cv, f, hexc('#FFF6E0'), 2); cherry(cv, 11, f[0][0] - 2)
    elif name == 'caipirinha':
        rows = glass_rocks(cv); f = fill(cv, rows, 0.2, [hexc('#EEF4D8', 220)])
        chunks(cv, f, GREEN); ice(cv, f, [(1, 0), (6, 3)]); wedge(cv, 16, 7, GREEN, LIME_IN)
    elif name == 'white-russian':
        rows = glass_rocks(cv); f = fill(cv, rows, 0.2, [hexc('#3A2012'), hexc('#F0E2C8')])
        ice(cv, f, [(2, 0), (7, 1)])
    elif name == 'long-island':
        rows = glass_highball(cv); f = fill(cv, rows, 0.2, [hexc('#9B5A2A')])
        ice(cv, f, [(1, 1), (4, 4), (1, 8)]); wedge(cv, 15, 3, LEMON, LEMON_IN); straw(cv, 10, 0, 10, hexc('#FFFFFF'))
    elif name == 'pina-colada':
        rows = glass_hurricane(cv); fill(cv, rows, 0.2, [hexc('#FFF4D2')])
        wedge(cv, 17, 2, LEMON, LEMON_IN); cherry(cv, 13, 4); umbrella(cv, 8, 2)
    elif name == 'mai-tai':
        rows = glass_rocks(cv); f = fill(cv, rows, 0.2, [hexc('#B5361F'), hexc('#E08A2C')])
        ice(cv, f, [(2, 1)]); mint(cv, 13, f[0][0] - 1); umbrella(cv, 7, 7)
    elif name == 'sex-on-the-beach':
        rows = glass_highball(cv); f = fill(cv, rows, 0.2, [hexc('#E8455A'), hexc('#FF9A2E')])
        ice(cv, f, [(1, 1), (4, 4)]); wheel(cv, 16, 4, ORANGE, ORANGE_IN); straw(cv, 10, 0, 10, PINK)
    elif name == 'tequila-sunrise':
        rows = glass_highball(cv); f = fill(cv, rows, 0.2, [hexc('#D2202A'), hexc('#FF7A1A'), hexc('#FFC233')])
        wheel(cv, 16, 4, ORANGE, ORANGE_IN); cherry(cv, 9, 4)
    elif name == 'moscow-mule':
        glass_mug(cv); cv.rect(7, 5, 14, 6, ICE); mint(cv, 9, 5); wedge(cv, 14, 3, GREEN, LIME_IN)
    elif name == 'paloma':
        rows = glass_highball(cv); f = fill(cv, rows, 0.2, [hexc('#F7A3A0')])
        ice(cv, f, [(1, 1), (4, 5)]); salt_rim(cv, rows); wheel(cv, 16, 5, hexc('#F06A5E'), hexc('#FFC4BC'))
    elif name == 'blue-lagoon':
        rows = glass_highball(cv); f = fill(cv, rows, 0.2, [hexc('#1EA7FF')])
        ice(cv, f, [(1, 1), (4, 4), (1, 8)]); wheel(cv, 16, 4, LEMON, LEMON_IN); straw(cv, 10, 0, 10, WHITE)
    elif name == 'bloody-mary':
        rows = glass_highball(cv); f = fill(cv, rows, 0.15, [hexc('#B3221A')])
        celery(cv, 13, 0, 12); wedge(cv, 8, 3, LEMON, LEMON_IN)
    elif name == 'jagerbomb':
        rows = glass_highball(cv); f = fill(cv, rows, 0.25, [hexc('#F2D02E')])
        cv.rect(10, 12, 13, 19, hexc('#3A1C10')); cv.vline(9, 11, 19, GLASS); cv.vline(14, 11, 19, GLASS)
        cv.hline(9, 14, 19, GLASS)
    elif name == 'b-52':
        rows = glass_shot(cv); fill(cv, rows, 0.1, [hexc('#3B2416'), hexc('#E9D7B0'), hexc('#C8761E')])
    else:
        raise ValueError(name)
    shine(cv, rows if name != 'moscow-mule' else [])
    return cv


def glass_beer_mug(cv):
    for y in range(6, 22):
        cv.set(5, y, GLASS)
        cv.set(15, y, GLASS)
    cv.hline(5, 15, 21, GLASS)
    cv.hline(6, 14, 20, GLASS_SHADE)
    # thick handle
    cv.hline(16, 18, 9, GLASS)
    cv.vline(18, 9, 17, GLASS)
    cv.vline(19, 10, 16, GLASS_SHADE)
    cv.hline(16, 18, 17, GLASS)
    return [(y, 6, 14) for y in range(6, 20)]


def glass_pint(cv):
    rows = []
    for i, y in enumerate(range(3, 22)):
        x0 = 6 + i // 7
        x1 = 17 - i // 7
        cv.set(x0, y, GLASS)
        cv.set(x1, y, GLASS)
        if y < 20:
            rows.append((y, x0 + 1, x1 - 1))
    cv.hline(8, 15, 21, GLASS)
    cv.hline(9, 14, 20, GLASS_SHADE)
    return rows


def glass_flute(cv):
    rows = []
    for y in range(2, 14):
        x0, x1 = (9, 14) if y < 11 else (10, 13)
        cv.set(x0, y, GLASS)
        cv.set(x1, y, GLASS)
        rows.append((y, x0 + 1, x1 - 1))
    cv.hline(10, 13, 14, GLASS)
    cv.vline(11, 14, 19, GLASS)
    cv.vline(12, 14, 19, GLASS_SHADE)
    cv.hline(8, 15, 20, GLASS)
    cv.hline(9, 14, 21, GLASS_SHADE)
    return rows


def head(cv, filled, color, rows_n=3):
    """Beer foam: a bubbly top that spills over the rim a little."""
    for i, (y, x0, x1) in enumerate(filled[:rows_n]):
        cv.hline(x0, x1, y, color)
    if filled:
        y, x0, x1 = filled[0]
        for x in range(x0 - 1, x1 + 2, 3):
            cv.set(x, y - 1, color)
            cv.set(x + 1, y - 1, color)


def draw_drink(name):
    cv = Canvas()
    GOLD = hexc('#F2B01E')
    FOAM = hexc('#FFF8E8')
    if name == 'beer':
        rows = glass_beer_mug(cv); f = fill(cv, rows, 0.0, [hexc('#E89A12'), GOLD])
        head(cv, f, FOAM); bubbles(cv, f[3:])
    elif name == 'beer-small':
        rows = glass_pint(cv); f = fill(cv, rows, 0.1, [hexc('#E89A12'), GOLD])
        head(cv, f, FOAM, 2); bubbles(cv, f[2:])
    elif name == 'ipa':
        rows = glass_pint(cv); f = fill(cv, rows, 0.1, [hexc('#D9771A'), hexc('#F09A2A')])
        head(cv, f, FOAM, 2); bubbles(cv, f[2:])
    elif name == 'dark-beer':
        rows = glass_beer_mug(cv); f = fill(cv, rows, 0.0, [hexc('#2E1408'), hexc('#4A2410')])
        head(cv, f, hexc('#E8C9A0'))
    elif name == 'radler':
        rows = glass_pint(cv); f = fill(cv, rows, 0.1, [hexc('#F7D94A'), hexc('#FBE77A')])
        head(cv, f, FOAM, 2); bubbles(cv, f[2:]); wheel(cv, 17, 4, LEMON, LEMON_IN)
    elif name == 'cider':
        rows = glass_pint(cv); f = fill(cv, rows, 0.1, [hexc('#E0A030')])
        bubbles(cv, f); ice(cv, f, [(1, 2), (5, 5)]); wedge(cv, 16, 2, hexc('#7BC142'), hexc('#F6F2C0'))
    elif name == 'alcohol-free':
        rows = glass_beer_mug(cv); f = fill(cv, rows, 0.0, [hexc('#F0C23C'), hexc('#F7D66A')])
        head(cv, f, FOAM); bubbles(cv, f[3:])
        # a small green "0" badge
        cv.rect(1, 1, 5, 7, hexc('#30D158')); cv.rect(2, 2, 4, 6, hexc('#0E7A2E')); cv.rect(3, 3, 3, 5, hexc('#30D158'))
    elif name == 'red-wine':
        rows = glass_wine(cv); fill(cv, rows, 0.45, [hexc('#7A0F1E'), hexc('#A3142A')])
    elif name == 'white-wine':
        rows = glass_wine(cv); fill(cv, rows, 0.45, [hexc('#E8D97A', 230), hexc('#F3E9A8', 230)])
    elif name == 'rose':
        rows = glass_wine(cv); fill(cv, rows, 0.45, [hexc('#F07A8A'), hexc('#F7A3AE')])
    elif name == 'spritzer':
        rows = glass_highball(cv); f = fill(cv, rows, 0.2, [hexc('#F3E9A8', 220)])
        bubbles(cv, f); ice(cv, f, [(1, 1), (4, 5)]); wheel(cv, 16, 4, LEMON, LEMON_IN)
    elif name == 'prosecco':
        rows = glass_flute(cv); f = fill(cv, rows, 0.15, [hexc('#F2D27A', 230)]); bubbles(cv, f)
    elif name == 'champagne':
        rows = glass_flute(cv); f = fill(cv, rows, 0.15, [hexc('#E8B84A'), hexc('#F2D27A')]); bubbles(cv, f)
        # sparkle
        for x, y in ((17, 3), (18, 2), (19, 3), (18, 4), (5, 7), (5, 9), (4, 8), (6, 8)):
            cv.set(x, y, hexc('#FFE98A'))
    elif name == 'shot':
        rows = glass_shot(cv); fill(cv, rows, 0.15, [hexc('#C8761E'), hexc('#E0952E')])
    elif name == 'shot-clear':
        rows = glass_shot(cv); fill(cv, rows, 0.15, [hexc('#E6EEF2', 200)])
    elif name == 'tequila':
        rows = glass_shot(cv); fill(cv, rows, 0.15, [hexc('#E8B84A')]); salt_rim(cv, rows)
        wedge(cv, 17, 9, GREEN, LIME_IN)
    elif name == 'jager':
        rows = glass_shot(cv); fill(cv, rows, 0.15, [hexc('#3A1C10'), hexc('#5A2E14')])
    elif name == 'whisky':
        rows = glass_rocks(cv); f = fill(cv, rows, 0.35, [hexc('#B8641A'), hexc('#D98A2E')])
        ice(cv, f, [(2, 0), (6, 1)])
    elif name == 'ouzo':
        rows = glass_rocks(cv); f = fill(cv, rows, 0.3, [hexc('#F2F2EC', 230)]); ice(cv, f, [(2, 0), (6, 2)])
    elif name == 'baileys':
        rows = glass_rocks(cv); f = fill(cv, rows, 0.35, [hexc('#C9A178'), hexc('#E2C49E')]); ice(cv, f, [(3, 0)])
    else:
        raise ValueError(name)
    shine(cv, rows)
    return cv


DRINKS = ['beer', 'beer-small', 'ipa', 'dark-beer', 'radler', 'cider', 'alcohol-free', 'red-wine', 'white-wine',
          'rose', 'spritzer', 'prosecco', 'champagne', 'shot', 'shot-clear', 'tequila', 'jager', 'whisky', 'ouzo',
          'baileys']


NAMES = ['mojito', 'aperol-spritz', 'hugo', 'gin-tonic', 'cuba-libre', 'whisky-cola', 'vodka-juice',
         'margarita', 'cosmopolitan', 'martini', 'espresso-martini', 'daiquiri', 'manhattan', 'old-fashioned',
         'negroni', 'whiskey-sour', 'caipirinha', 'white-russian', 'long-island', 'pina-colada', 'mai-tai',
         'sex-on-the-beach', 'tequila-sunrise', 'moscow-mule', 'paloma', 'blue-lagoon', 'bloody-mary',
         'jagerbomb', 'b-52']


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    canvases = []
    for name in NAMES:
        cv = draw(name)
        cv.png(os.path.join(out, f'cocktail-{name}.png'))
        canvases.append(cv)
    for name in DRINKS:
        cv = draw_drink(name)
        cv.png(os.path.join(out, f'drink-{name}.png'))
        canvases.append(cv)
    if len(sys.argv) > 2:
        # Contact sheet: 7 per row on a dark background, for checking by eye.
        cols, s, pad = 7, 5, 6
        rows_n = (len(canvases) + cols - 1) // cols
        cell = N * s + pad
        w, h = cols * cell + pad, rows_n * cell + pad
        bg = (14, 17, 22, 255)
        img = [[bg] * w for _ in range(h)]
        for i, cv in enumerate(canvases):
            ox, oy = pad + (i % cols) * cell, pad + (i // cols) * cell
            for y in range(N * s):
                for x in range(N * s):
                    p = cv.px[y // s][x // s]
                    if p[3]:
                        a = p[3] / 255
                        img[oy + y][ox + x] = tuple(int(p[k] * a + bg[k] * (1 - a)) for k in range(3)) + (255,)
        raw = bytearray()
        for row in img:
            raw.append(0)
            for p in row:
                raw.extend(bytes(p))
        write_png(sys.argv[2], w, h, raw)
    print('wrote', len(canvases))


if __name__ == '__main__':
    main()
