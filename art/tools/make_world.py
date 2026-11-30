"""Gera a arte do cenário em art/world/: túmulo, cruz da morte, espinhos, boneco, fragmento e partículas.
Uso:  python art/tools/make_world.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from pixel import Canvas  # noqa: E402
from make_player import head_rows  # noqa: E402
from PIL import Image  # noqa: E402

OUT = os.path.join(os.path.dirname(__file__), "..", "world")


def save(cv, name):
    cv.image().save(os.path.join(OUT, name))


def grave():
    cv = Canvas(32, 32)
    # lápide (topo arredondado)
    for y in range(8, 29):
        for x in range(5, 19):
            dx = x - 11.5
            if y < 13 and dx * dx + (y - 13) ** 2 * 1.4 > 44:
                continue
            col = "s"
            if x <= 6:
                col = "t"
            elif x >= 17:
                col = "S"
            cv.put(x, y, col)
    # cruz gravada
    cv.line(11, 13, 11, 21, "S")
    cv.line(12, 13, 12, 21, "S")
    cv.line(9, 15, 14, 15, "S")
    # rachadura
    cv.line(15, 9, 14, 12, "S")
    cv.line(14, 12, 16, 15, "S")
    # monte de terra
    for x in range(2, 30):
        top = 27 if 6 <= x <= 27 else 29
        for y in range(top, 32):
            cv.put(x, y, "N" if (x + y) % 3 == 0 else "n")
    for x in (24, 25):
        cv.put(x, 26, "n")
    # ossinho no monte
    cv.line(21, 28, 25, 28, "B")
    cv.outline()
    save(cv, "grave.png")


def cross_frame(stage):
    cv = Canvas(32, 48)
    # monte e pilha de ossos na base
    for x in range(4, 28):
        for y in range(44, 48):
            cv.put(x, y, "N" if (x * 7 + y) % 4 == 0 else "n")
    cv.line(6, 43, 12, 41, "B")
    cv.line(19, 41, 26, 43, "B")
    cv.line(9, 44, 14, 43, "b")
    cv.put(13, 41, "B"); cv.put(18, 42, "B")
    # poste vertical
    for y in range(3, 46):
        cv.put(15, y, "w")
        cv.put(16, y, "v")
    # travessa
    right_end = 25 if stage < 2 else 21
    for x in range(6, right_end + 1):
        cv.put(x, 12, "w")
        cv.put(x, 13, "v")
    if stage >= 2:  # ponta quebrada pendurada
        cv.line(22, 14, 24, 17, "w")
    # trapo do manto pendurado
    for r in range(9):
        y = 20 + r
        hw = 4 - r * 0.25
        for x in range(int(16 - hw), int(16 + hw) + 1):
            if r == 8 and x % 2:
                continue
            cv.put(x, y, "c" if x > 16 + hw - 2 else "C")
    # cachecol amarrado no poste, cauda caindo para a esquerda
    for x in range(12, 20):
        cv.put(x, 20, "R")
    cv.line(12, 21, 9, 30, "R")
    cv.line(11, 21, 8, 29, "q")
    # crânio pendurado
    eyes = ["normal", "normal", "dim"][stage]
    rows = head_rows(eyes)
    cv.blit(rows, 10, 8)
    if stage >= 1:
        cv.line(18, 8, 16, 11, "d")
        cv.line(15, 26, 16, 31, "v")
        cv.erase(8, 12)
    if stage >= 2:
        cv.line(12, 9, 14, 12, "d")
        cv.line(16, 11, 19, 13, "d")
        cv.line(15, 33, 16, 38, "w")
    cv.outline()
    return cv.image()


def death_cross():
    sheet = Image.new("RGBA", (32 * 3, 48), (0, 0, 0, 0))
    for i in range(3):
        sheet.paste(cross_frame(i), (i * 32, 0))
    sheet.save(os.path.join(OUT, "death_cross.png"))


def spikes():
    """Espinhos de osso do tamanho de 1 tile (16x12)."""
    cv = Canvas(16, 12)
    for i in range(3):
        bx = 1 + i * 5
        for y in range(1, 11):
            hw = (y - 1) * 0.24
            for x in range(int(round(bx + 2 - hw)), int(round(bx + 2 + hw)) + 1):
                cv.put(x, y, "b" if x > bx + 2 else "B")
    for x in range(0, 16):
        cv.put(x, 11, "d")
    cv.outline()
    save(cv, "spikes.png")


def dummy():
    cv = Canvas(26, 42)
    for y in range(18, 40):
        cv.put(12, y, "w"); cv.put(13, y, "v")
    cv.line(6, 39, 19, 39, "v"); cv.line(7, 38, 18, 38, "w")
    cv.ellipse(12.5, 22, 7, 8.5, "y")
    for y in range(14, 31):
        for x in range(16, 21):
            if cv.get(x, y) == "y":
                cv.put(x, y, "Y")
    cv.line(8, 18, 17, 28, "Y"); cv.line(10, 15, 19, 24, "Y")
    cv.line(7, 14, 18, 14, "Y")  # corda
    cv.ellipse(12.5, 8, 5.5, 5.5, "y")
    for y in range(3, 14):
        for x in range(15, 19):
            if cv.get(x, y) == "y":
                cv.put(x, y, "Y")
    for ox in (10, 15):  # olhos em X costurados
        cv.put(ox - 1, 6, "v"); cv.put(ox + 1, 8, "v"); cv.put(ox, 7, "v")
        cv.put(ox + 1, 6, "v"); cv.put(ox - 1, 8, "v")
    cv.line(10, 11, 15, 11, "v")
    cv.outline()
    save(cv, "dummy.png")


def shard():
    cv = Canvas(9, 9)
    cv.blit(["...W...", "..WBb..", ".WBBBb.", "..BBb..", "...b..."], 1, 2)
    cv.put(4, 1, "B")
    cv.outline()
    save(cv, "shard.png")


def chip():
    cv = Canvas(5, 5)
    cv.blit(["BB", "Bb"], 1, 1)
    cv.put(3, 2, "b")
    cv.outline()
    save(cv, "chip.png")
    d = Canvas(3, 3)
    d.blit(["nN", "Nn"], 0, 0)
    save(d, "dirt.png")


def bone_wings():
    """Asas de osso do pulo duplo: 4 quadros de 48x24, abrindo."""
    import math
    sheet = Image.new("RGBA", (48 * 4, 24), (0, 0, 0, 0))
    for f, grow in enumerate([0.45, 0.8, 1.0, 1.0]):
        cv = Canvas(48, 24)
        for side in (-1, 1):
            for k, (ang, ln) in enumerate([(15, 15), (40, 13), (65, 10)]):
                a = math.radians(ang + (8 if f >= 2 else 0))
                L = ln * grow
                x0, y0 = 24 + side * 3, 16
                x1 = x0 + side * math.cos(a) * L
                y1 = y0 - math.sin(a) * L
                cv.line(x0, y0, x1, y1, "B" if f < 3 else "b")
                cv.put(x1, y1, "B"); cv.put(x1 + side, y1, "B"); cv.put(x1, y1 - 1, "B")
                if f in (1, 2):
                    cv.put((x0 + x1) / 2, (y0 + y1) / 2 + 1, "e")
        cv.outline()
        sheet.paste(cv.image(), (f * 48, 0))
    sheet.save(os.path.join(OUT, "bone_wings.png"))


def dust():
    d = Canvas(3, 3)
    d.blit(["tt", "ts"], 0, 0)
    save(d, "dust.png")


def platform():
    cv = Canvas(64, 10)
    for x in range(64):
        for y in range(10):
            cv.put(x, y, "S" if y > 2 else "s")
        cv.put(x, 0, "t")
    for x in range(3, 64, 9):
        cv.line(x, 4, x + 3, 6, "g")
    cv.line(10, 9, 22, 9, "B")
    cv.outline()
    save(cv, "platform.png")


def rib_corpse():
    """Ossada de outro esqueleto caída no chão (48x24). Quadro 2: sem a costela que você tirou."""
    from pixel import rotate_rows
    sheet = Image.new("RGBA", (48 * 2, 24), (0, 0, 0, 0))
    for f in range(2):
        cv = Canvas(48, 24)
        for x in range(8, 42):   # trapo do manto embaixo
            cv.put(x, 22, "c"); cv.put(x, 21, "C" if x % 5 else "c")
        for x in range(15, 39):  # coluna deitada
            cv.put(x, 20, "b" if x % 3 == 0 else "B")
        import math
        for i, rx in enumerate(range(17, 37, 4)):   # caixa torácica: arcos altos saindo da coluna
            hgt = 10 - abs(i - 2) * 1.5
            if f == 1 and i == 2:
                for k in range(3):
                    cv.put(rx, 19 - k, "d")
                cv.put(rx + 1, 16, "d")             # toco quebrado
                continue
            for k in range(13):
                a = math.pi * k / 12
                x = rx + 1.6 - math.cos(a) * 1.6
                y = 20 - math.sin(a) * hgt
                cv.put(x, y, "B" if k < 8 else "b")
        cv.line(38, 21, 45, 19, "B"); cv.put(46, 19, "b")       # perna
        cv.line(17, 21, 11, 22, "b")                              # braço
        rows = [r.replace("e", "E").replace("f", "E") for r in head_rows()]
        rr = rotate_rows(rows, -18)
        last = max(i for i, r in enumerate(rr) if r.strip("."))
        cv.blit(rr, 0, 22 - last)
        cv.outline()
        sheet.paste(cv.image(), (f * 48, 0))
    sheet.save(os.path.join(OUT, "rib_corpse.png"))


if __name__ == "__main__":
    bone_wings(); dust(); platform(); rib_corpse()
    os.makedirs(OUT, exist_ok=True)
    grave(); death_cross(); spikes(); dummy(); shard(); chip()
    # prévia ampliada
    imgs = [Image.open(os.path.join(OUT, n)) for n in ["grave.png", "death_cross.png", "spikes.png", "dummy.png", "shard.png", "chip.png"]]
    w = sum(i.width for i in imgs) + 8 * len(imgs)
    prev = Image.new("RGBA", (w, 48), (40, 40, 48, 255))
    x = 0
    for i in imgs:
        prev.paste(i, (x, 48 - i.height), i); x += i.width + 8
    prev.resize((prev.width * 4, prev.height * 4), Image.NEAREST).save(os.path.join(os.path.dirname(__file__), "preview_world.png"))
    print("ok")
