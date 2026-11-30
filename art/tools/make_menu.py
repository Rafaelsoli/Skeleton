"""Peças em pixel art do menu de pausa (art/menu/): nicho do retrato, encaixes dos ossos,
cantoneiras do cursor, tecla, placa de descrição e fundo de tijolos.
Uso:  python art/tools/make_menu.py   (depois de make_tiles.py)
"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
from pixel import Canvas  # noqa: E402
from make_player import head_rows  # noqa: E402
from PIL import Image  # noqa: E402

HERE = os.path.dirname(__file__)
OUT = os.path.join(HERE, "..", "menu")
rnd = random.Random(5)


def save(cv, name):
    cv.image().save(os.path.join(OUT, name))


def niche():
    """Nicho de catacumba (112x150) com arco, pedras irregulares e um crânio na pedra-chave."""
    W, H = 112, 150
    cv = Canvas(W, H)
    cx, top, r = 55.5, 54, 38
    inner_l, inner_r, floor = 18, 93, 128

    def inside(x, y):
        if y >= floor or x < inner_l or x > inner_r:
            return False
        if y < top:
            return (x - cx) ** 2 + (y - top) ** 2 <= r * r
        return True

    def outer(x, y):
        if y > floor + 10 or x < 6 or x > W - 7:
            return False
        if y < top:
            return (x - cx) ** 2 + (y - top) ** 2 <= (r + 12) ** 2
        return True

    # pedras da moldura (blocos irregulares)
    for y in range(H):
        for x in range(W):
            if outer(x, y) and not inside(x, y):
                bx = (x + (y // 7) * 5) // 9
                by = y // 7
                shade = "s" if (bx * 7 + by * 3) % 5 else "S"
                if (x + (y // 7) * 5) % 9 == 0 or y % 7 == 0:
                    shade = "g"   # rejunte
                cv.put(x, y, shade)
    # luz no lado de cima/esquerdo do arco interno
    for y in range(H):
        for x in range(W):
            if inside(x, y) and not inside(x - 1, y - 1) and cv.get(x - 1, y - 1):
                cv.put(x - 1, y - 1, "t")
    # interior escuro com tijolinhos apagados
    for y in range(H):
        for x in range(W):
            if inside(x, y):
                c = "E"
                if y % 8 == 0 and rnd.random() < 0.7:
                    c = "g"
                elif (x + (y // 8) * 6) % 12 == 0 and rnd.random() < 0.5:
                    c = "g"
                cv.put(x, y, c)
    # parapeito
    for y in range(floor, floor + 9):
        for x in range(4, W - 4):
            cv.put(x, y, "t" if y == floor else ("s" if y < floor + 6 else "S"))
    # crânio na pedra-chave
    rows = [r_.replace("e", "E").replace("f", "E") for r_ in head_rows()]
    cv.blit(rows, int(cx) - 6, top - r - 10)
    # ossinhos e um crânio no parapeito
    cv.line(10, floor - 1, 16, floor - 2, "b")
    cv.line(96, floor - 2, 101, floor - 1, "b")
    for y in range(3):
        for x in range(4):
            cv.put(98 + x, floor - 5 + y, "B" if (x, y) != (1, 1) else "E")
    cv.outline()
    save(cv, "niche.png")


def socket(size, kind, name):
    """Encaixe redondo entalhado na pedra. kind: plain | equipped | gold."""
    cv = Canvas(size, size)
    c = (size - 1) / 2.0
    R = size / 2.0 - 1.2
    ring, ring_lo, ring_hi = {"plain": ("s", "S", "t"), "equipped": ("b", "d", "B"), "gold": ("Q", "U", "W")}[kind]
    for y in range(size):
        for x in range(size):
            d = math.hypot(x - c, y - c)
            if d <= R - 3.2:
                cv.put(x, y, "E" if d < R - 5 else "g")
            elif d <= R:
                # luz vem de cima à esquerda
                lit = (x - c) + (y - c) < -R * 0.4
                dark = (x - c) + (y - c) > R * 0.5
                cv.put(x, y, ring_hi if lit else (ring_lo if dark else ring))
    if kind == "equipped":
        for k in range(10):   # brasa fraquinha por dentro
            a = k / 10 * 2 * math.pi
            cv.put(c + math.cos(a) * (R - 4), c + math.sin(a) * (R - 4), "q")
    # lasquinhas na pedra (fica menos "perfeito")
    for k in range(2):
        a = rnd.uniform(0, 2 * math.pi)
        cv.erase(round(c + math.cos(a) * R), round(c + math.sin(a) * R))
    cv.outline()
    save(cv, name)


def cursor_corner():
    cv = Canvas(8, 8)
    cv.line(1, 1, 6, 1, "B"); cv.line(1, 2, 5, 2, "b")
    cv.line(1, 1, 1, 6, "B"); cv.line(2, 2, 2, 5, "b")
    cv.put(6, 1, "W"); cv.put(1, 6, "W")
    cv.outline()
    save(cv, "cursor_corner.png")


def keycap():
    cv = Canvas(14, 13)
    for y in range(1, 12):
        for x in range(1, 13):
            if (x in (1, 12)) and (y in (1, 11)):
                continue
            cv.put(x, y, "G" if y < 9 else "g")
    for x in range(2, 12):
        cv.put(x, 1, "d")
    cv.outline()
    save(cv, "keycap.png")


def plaque():
    """Placa de pedra escura (nine-patch 24x24, margem 6) com quinas de osso."""
    cv = Canvas(24, 24)
    for y in range(1, 23):
        for x in range(1, 23):
            cv.put(x, y, "h")
    for i in range(1, 23):
        cv.put(i, 1, "S"); cv.put(1, i, "S"); cv.put(i, 22, "g"); cv.put(22, i, "g")
    for (x, y) in [(1, 1), (22, 1), (1, 22), (22, 22)]:
        for dx, dy in [(0, 0), (1 if x < 10 else -1, 0), (0, 1 if y < 10 else -1)]:
            cv.put(x + dx, y + dy, "b")
    cv.outline()
    save(cv, "plaque.png")


def bricks():
    """Fundo de tijolos de catacumba (64x64, repete), feito com os tiles do mapa."""
    tiles = Image.open(os.path.join(HERE, "..", "world", "tiles.png"))
    out = Image.new("RGBA", (64, 64))
    pick = [(0, 3), (1, 3), (0, 3), (2, 3), (1, 3), (0, 3), (3, 3), (0, 3),
            (1, 3), (0, 3), (1, 3), (0, 3), (0, 3), (7, 3), (1, 3), (0, 3)]
    for i, (tx, ty) in enumerate(pick):
        tile = tiles.crop((tx * 16, ty * 16, tx * 16 + 16, ty * 16 + 16))
        out.paste(tile, ((i % 4) * 16, (i // 4) * 16))
    out.save(os.path.join(OUT, "bricks.png"))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    niche()
    for size, suffix in [(26, ""), (36, "_big"), (50, "_huge")]:
        for kind in ("plain", "equipped", "gold"):
            socket(size, kind, f"socket_{kind}{suffix}.png")
    cursor_corner(); keycap(); plaque(); bricks()
    names = ["niche", "socket_plain", "socket_equipped", "socket_gold", "socket_plain_big", "socket_gold_huge",
             "cursor_corner", "keycap", "plaque", "bricks"]
    imgs = [Image.open(os.path.join(OUT, n + ".png")) for n in names]
    prev = Image.new("RGBA", (sum(i.width + 6 for i in imgs), 152), (30, 28, 36, 255))
    x = 0
    for i in imgs:
        prev.paste(i, (x, 0), i); x += i.width + 6
    prev.resize((prev.width * 3, prev.height * 3), Image.NEAREST).save(os.path.join(HERE, "preview_menu.png"))
    print("ok")
