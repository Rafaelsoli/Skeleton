"""Tileset do Ossuário (16x16) + fundo em parallax + velas.

art/world/tiles.png (8x4 tiles):
  linha 0: topo-esq, topo, topo var., topo-dir, topo isolado, plataforma esq/meio/dir (atravessável)
  linha 1: parede-esq, miolo, miolo c/ crânio, parede-dir, miolo rachado, miolo c/ ossos, pilar, miolo escuro
  linha 2: teto-esq, teto, teto c/ gotejo, teto-dir, (livre), (livre), base do pilar, bloco isolado
  linha 3: (fundo, sem colisão) tijolo, tijolo var., nicho c/ crânio, nicho c/ 2 crânios,
           pilha de ossos, crânio solto, corrente, nicho vazio
Uso:  python art/tools/make_tiles.py
"""
import math
import os
import random

from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "world")
T = 16
rnd = random.Random(11)

STONE_D = (30, 27, 36)
STONE = (44, 40, 52)
STONE_L = (60, 55, 70)
EDGE = (96, 90, 108)
EDGE_L = (128, 122, 138)
OUTL = (16, 13, 20)
BONE = (214, 204, 182)
BONE_S = (160, 148, 126)
BONE_D = (104, 94, 80)
HOLE = (9, 7, 11)
BRICK = (24, 21, 29)
BRICK_L = (31, 28, 37)
MORTAR = (16, 14, 20)
WOOD = (92, 64, 44)
WOOD_D = (60, 42, 30)
EMBER = (232, 72, 48)


def new():
    return Image.new("RGBA", (T, T), (0, 0, 0, 0))


def px(img, x, y, c):
    if 0 <= x < T and 0 <= y < T:
        img.putpixel((x, y), c + (255,) if len(c) == 3 else c)


def stone_fill(img, seed):
    r = random.Random(seed)
    for y in range(T):
        for x in range(T):
            n = r.random()
            px(img, x, y, STONE_D if n < 0.18 else (STONE_L if n > 0.93 else STONE))
    # rachaduras/blocos
    for _ in range(2):
        x, y = r.randint(1, 13), r.randint(2, 13)
        for i in range(r.randint(2, 4)):
            px(img, x + i, y + (i % 2), STONE_D)


def top_edge(img, left=False, right=False):
    for x in range(T):
        px(img, x, 0, EDGE_L)
        px(img, x, 1, EDGE)
        px(img, x, 2, STONE_L if x % 3 else EDGE)
    for x in range(0, T, 5):   # poeira de osso na borda
        px(img, x + 1, 0, BONE_S)
    if left:
        for y in range(T):
            px(img, 0, y, OUTL)
            px(img, 1, y, EDGE if y < 3 else STONE_L)
        px(img, 1, 0, OUTL)
    if right:
        for y in range(T):
            px(img, T - 1, y, OUTL)
            px(img, T - 2, y, STONE_D)
        px(img, T - 2, 0, OUTL)


def side(img, left=False, right=False):
    if left:
        for y in range(T):
            px(img, 0, y, OUTL)
            px(img, 1, y, STONE_L)
    if right:
        for y in range(T):
            px(img, T - 1, y, OUTL)
            px(img, T - 2, y, STONE_D)


def bottom(img, left=False, right=False, drip=False):
    for x in range(T):
        px(img, x, T - 1, OUTL)
        px(img, x, T - 2, STONE_D)
    if drip:
        for x in (4, 11):
            px(img, x, T - 1, STONE_D)
    side(img, left, right)


def skull_small(img, ox, oy, dim=1.0):
    def c(col):
        return tuple(int(v * dim) for v in col)
    rows = [".BBB.", "BBBBB", "BEBEB", "BBBBB", ".bdb."]
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch == "B":
                px(img, ox + i, oy + j, c(BONE))
            elif ch == "b":
                px(img, ox + i, oy + j, c(BONE_S))
            elif ch == "d":
                px(img, ox + i, oy + j, c(BONE_D))
            elif ch == "E":
                px(img, ox + i, oy + j, HOLE)


def bones_in(img, seed):
    r = random.Random(seed)
    for _ in range(2):
        x, y = r.randint(2, 10), r.randint(4, 12)
        for i in range(4):
            px(img, x + i, y, BONE_D)
        px(img, x - 1, y - 1, BONE_D); px(img, x + 4, y + 1, BONE_D)


def brick(img, seed, light=False):
    r = random.Random(seed)
    for y in range(T):
        for x in range(T):
            px(img, x, y, BRICK_L if (light and r.random() < 0.3) else BRICK)
    for y in (0, 8):
        for x in range(T):
            px(img, x, y, MORTAR)
    for y in range(1, 8):
        px(img, 5, y, MORTAR)
    for y in range(9, 16):
        px(img, 12, y, MORTAR)


def niche(img, skulls):
    brick(img, 5)
    for y in range(3, 14):
        for x in range(3, 13):
            if y < 6 and (x - 7.5) ** 2 + (y - 6) ** 2 > 21:
                continue
            px(img, x, y, HOLE)
    if skulls >= 1:
        skull_small(img, 6, 8, 0.65)
    if skulls >= 2:
        skull_small(img, 3, 9, 0.5)
        skull_small(img, 8, 9, 0.5)


def platform(img, part):
    for x in range(T):
        px(img, x, 0, OUTL)
        px(img, x, 1, WOOD)
        px(img, x, 2, WOOD)
        px(img, x, 3, WOOD_D)
        px(img, x, 4, OUTL)
    for x in range(2, T, 6):
        px(img, x, 2, WOOD_D)
    if part == "l":
        for y in range(0, 5):
            px(img, 0, y, OUTL)
        for y in range(5, 11):
            px(img, 2, y, WOOD_D)
    if part == "r":
        for y in range(0, 5):
            px(img, T - 1, y, OUTL)
        for y in range(5, 11):
            px(img, T - 3, y, WOOD_D)
    if part == "m":
        for x in (5, 6, 7, 8, 9, 10):   # ossinho amarrado na ponte
            px(img, x, 3, BONE_S)


def tiles():
    sheet = Image.new("RGBA", (T * 8, T * 4), (0, 0, 0, 0))

    def put(col, row, img):
        sheet.paste(img, (col * T, row * T), img)

    # linha 0
    for col, (l, r, seed) in enumerate([(True, False, 1), (False, False, 2), (False, False, 3), (False, True, 4), (True, True, 5)]):
        img = new(); stone_fill(img, seed); top_edge(img, l, r)
        if col == 2:
            skull_small(img, 9, 5, 0.55)
        put(col, 0, img)
    for col, part in zip((5, 6, 7), ("l", "m", "r")):
        img = new(); platform(img, part); put(col, 0, img)
    # linha 1
    specs = [("l", 11), ("", 12), ("skull", 13), ("r", 14), ("crack", 15), ("bones", 16), ("pillar", 17), ("dark", 18)]
    for col, (kind, seed) in enumerate(specs):
        img = new(); stone_fill(img, seed)
        if kind == "l":
            side(img, left=True)
        elif kind == "r":
            side(img, right=True)
        elif kind == "skull":
            skull_small(img, 5, 5, 0.5)
        elif kind == "crack":
            for i in range(8):
                px(img, 3 + i, 4 + int(i * 0.8), STONE_D)
        elif kind == "bones":
            bones_in(img, seed)
        elif kind == "pillar":
            side(img, True, True)
        elif kind == "dark":
            for y in range(T):
                for x in range(T):
                    if (x + y) % 3 == 0:
                        px(img, x, y, STONE_D)
        put(col, 1, img)
    # linha 2
    for col, (l, r, drip) in enumerate([(True, False, False), (False, False, False), (False, False, True), (False, True, False)]):
        img = new(); stone_fill(img, 30 + col); bottom(img, l, r, drip); put(col, 2, img)
    img = new(); stone_fill(img, 36); bottom(img, True, True); put(6, 2, img)
    img = new(); stone_fill(img, 37); top_edge(img, True, True); bottom(img, True, True); put(7, 2, img)
    # linha 3 (fundo)
    img = new(); brick(img, 40); put(0, 3, img)
    img = new(); brick(img, 41, True); put(1, 3, img)
    img = new(); niche(img, 1); put(2, 3, img)
    img = new(); niche(img, 2); put(3, 3, img)
    img = new()   # pilha de ossos (detalhe sobre o chão)
    for i, (x, y, l) in enumerate([(2, 13, 6), (6, 12, 6), (4, 11, 5), (9, 14, 5)]):
        for k in range(l):
            px(img, x + k, y, BONE_S if k % 4 else BONE)
    skull_small(img, 6, 7, 0.9)
    put(4, 3, img)
    img = new(); skull_small(img, 6, 11, 0.95); put(5, 3, img)
    img = new()   # corrente
    for y in range(0, T, 3):
        px(img, 7, y, (70, 66, 78)); px(img, 8, y + 1, (70, 66, 78)); px(img, 7, y + 2, (52, 48, 60))
    put(6, 3, img)
    img = new(); niche(img, 0); put(7, 3, img)
    sheet.save(os.path.join(OUT, "tiles.png"))
    return sheet


def candles():
    """Vela de osso com chama animada: 3 quadros de 8x16."""
    sheet = Image.new("RGBA", (8 * 3, 16), (0, 0, 0, 0))
    flames = [["..f..", ".fFf.", ".FeF.", "..e.."], [".f...", "..fF.", ".FeF.", "..e.."], ["...f.", ".Ff..", ".FeF.", "..e.."]]
    for i, fl in enumerate(flames):
        img = Image.new("RGBA", (8, 16), (0, 0, 0, 0))
        for j, row in enumerate(fl):
            for k, ch in enumerate(row):
                col = {"f": (255, 214, 140), "F": (255, 160, 70), "e": (220, 70, 40)}.get(ch)
                if col:
                    img.putpixel((1 + k, 2 + j), col + (255,))
        for y in range(6, 15):
            for x in range(2, 6):
                img.putpixel((x, y), (BONE if x < 4 else BONE_S) + (255,))
        img.putpixel((3, 6), (BONE_D + (255,)))
        for x in range(1, 7):
            img.putpixel((x, 15), (OUTL + (255,)))
        sheet.paste(img, (i * 8, 0))
    sheet.save(os.path.join(OUT, "candle.png"))


def parallax():
    """Fundo distante (arcos de catacumba) e médio (pilares e correntes), repetem na horizontal."""
    W, H = 256, 270
    far = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    col = (22, 19, 28, 255)
    for ax in range(0, W, 64):   # arcos
        for y in range(60, H):
            for x in range(ax, ax + 64):
                dx = x - (ax + 32)
                inside = abs(dx) < 22 and (y > 110 or dx * dx + (y - 110) ** 2 < 22 * 22)
                if not inside:
                    far.putpixel((x % W, y), col)
        # crânios nos pilares do fundo
        for k in range(4):
            yy = 130 + k * 30
            for (sx, sy) in [(0, 0), (1, 0), (2, 0), (-1, 1), (3, 1), (0, 2), (2, 2)]:
                far.putpixel(((ax + 2 + sx) % W, yy + sy), (34, 30, 40, 255))
    far.save(os.path.join(OUT, "bg_far.png"))

    mid = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for px_ in (40, 170):
        for y in range(0, H):
            w = 14 if y < 230 else 20
            for x in range(px_ - w // 2, px_ + w // 2):
                c = (30, 26, 36, 255) if x > px_ - w // 2 + 2 else (38, 34, 46, 255)
                mid.putpixel((x, y), c)
    for cx in (100, 220):   # correntes
        for y in range(0, rnd.randint(80, 140), 3):
            mid.putpixel((cx, y), (46, 42, 54, 255)); mid.putpixel((cx + 1, y + 1), (46, 42, 54, 255))
    mid.save(os.path.join(OUT, "bg_mid.png"))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    s = tiles(); candles(); parallax()
    prev = Image.new("RGBA", (s.width, s.height), (12, 10, 16, 255))
    prev.paste(s, (0, 0), s)
    prev.resize((prev.width * 5, prev.height * 5), Image.NEAREST).save(os.path.join(os.path.dirname(__file__), "preview_tiles.png"))
    print("ok")
