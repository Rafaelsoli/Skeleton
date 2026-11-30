"""Gera os ícones da HUD (estilo Hollow Knight) em art/hud/.
Uso:  python art/tools/make_hud.py
"""
import math
import os
import shutil
import sys

sys.path.insert(0, os.path.dirname(__file__))
from pixel import Canvas  # noqa: E402
from make_player import head_rows  # noqa: E402
from PIL import Image  # noqa: E402

OUT = os.path.join(os.path.dirname(__file__), "..", "hud")


def save(cv, name):
    cv.image().save(os.path.join(OUT, name))


def vessel():
    # moldura circular de osso com chifres, interior escuro
    cv = Canvas(40, 40)
    cx, cy = 19.5, 21.5
    for y in range(40):
        for x in range(40):
            d = math.hypot(x - cx, y - cy)
            if d <= 13.2:
                cv.put(x, y, "g" if d < 11 else "G")
            elif d <= 15.5:
                ang = math.atan2(y - cy, x - cx)
                cv.put(x, y, "B" if ang < 0.4 and ang > -2.6 else "b")
    # chifres no topo
    for side in (-1, 1):
        bx = cx + side * 9
        for i in range(9):
            cv.put(bx + side * (i * 0.5), 11 - i, "B")
            cv.put(bx + side * (i * 0.5) + side, 11 - i + 1, "b")
    # pontinha embaixo
    cv.line(19, 37, 19, 39, "b"); cv.line(20, 37, 20, 38, "b")
    cv.outline()
    save(cv, "vessel.png")


def skull():
    cv = Canvas(15, 14)
    cv.blit(head_rows(), 1, 1)
    cv.outline()
    save(cv, "skull.png")
    cv = Canvas(15, 14)
    rows = [r.replace("B", "b") for r in head_rows("dark")]
    cv.blit(rows, 1, 1)
    cv.line(8, 1, 6, 5, "d"); cv.line(6, 5, 8, 9, "d")
    cv.outline()
    save(cv, "skull_broken.png")


RIB = [
    "...BBBb",
    "..BBBb.",
    ".BBBb..",
    ".BBBb..",
    "BBBb...",
    "BBBb...",
    "BBBb...",
    "BBBb...",
    ".BBBb..",
    ".BBBb..",
    "..BBBb.",
    "...BBBb",
]


def ribs():
    cv = Canvas(9, 14)
    cv.blit(RIB, 1, 1, flip=True)
    cv.outline()
    save(cv, "rib.png")
    cv = Canvas(9, 14)
    cv.blit([r.replace("B", "G").replace("b", "g") for r in RIB], 1, 1, flip=True)
    cv.outline()
    save(cv, "rib_empty.png")


def spine(broken):
    cv = Canvas(11, 15)
    for i, y in enumerate((2, 6, 10)):
        off = 1 if (broken and i == 1) else 0
        col, sh = ("b", "d") if broken else ("B", "b")
        cv.rect(3 + off, y, 7 + off, y + 2, col)
        cv.put(2 + off, y + 1, sh); cv.put(8 + off, y + 1, sh)
        cv.put(7 + off, y + 2, sh)
    if broken:
        cv.line(4, 7, 8, 9, "d")
    cv.outline()
    save(cv, "spine_broken.png" if broken else "spine.png")


def arm(broken):
    cv = Canvas(15, 9)
    col, sh = ("b", "d") if broken else ("B", "b")
    for x in range(3, 12):
        if broken and x in (7, 8):
            continue
        cv.put(x, 4, col); cv.put(x, 5, sh)
    for ex in (1, 12):
        cv.rect(ex, 3, ex + 1, 6, col)
    if broken:
        cv.put(6, 3, col); cv.put(9, 6, col)
    cv.outline()
    save(cv, "arm_broken.png" if broken else "arm.png")


def bar():
    cv = Canvas(64, 5)
    for x in range(0, 62):
        cv.put(x, 2, "B" if x < 50 else "b")
        if x < 44:
            cv.put(x, 3, "b")
    cv.outline()
    save(cv, "bar.png")


def frame(size, border, knob, name, light="B", shade="b", dark="d", knob_col="B", inner="H"):
    """Moldura de osso para NinePatchRect (margem = border + knob)."""
    cv = Canvas(size, size)
    last = size - 1
    cv.rect(2, 2, last - 2, last - 2, "h")
    for i in range(1, size - 1):
        for t in range(border):
            cv.put(i, 1 + t, light if t == 0 else shade)           # topo
            cv.put(1 + t, i, light if t == 0 else shade)           # esquerda
            cv.put(i, last - 1 - t, shade if t == 0 else dark)     # base
            cv.put(last - 1 - t, i, shade if t == 0 else dark)     # direita
    for t in range(border, border + 1):
        for i in range(1 + border, size - 1 - border):
            cv.put(i, 1 + t, inner); cv.put(1 + t, i, inner)
    for cx, cy in [(2, 2), (last - 2, 2), (2, last - 2), (last - 2, last - 2)]:
        cv.ellipse(cx, cy, knob, knob, knob_col)
        cv.put(cx + 1, cy + 1, shade)
    cv.outline()
    save(cv, name)


def title_ornament():
    cv = Canvas(40, 7)
    cv.line(0, 3, 30, 3, "b")
    cv.line(4, 2, 30, 2, "B")
    cv.ellipse(34, 3, 2.6, 2.6, "B")
    cv.put(34, 3, "E"); cv.put(35, 2, "e")
    cv.outline()
    save(cv, "ornament.png")


def part_icons():
    # Foice do Ceifador (lendária)
    cv = Canvas(17, 17)
    cv.line(3, 15, 12, 3, "v")
    cv.line(4, 15, 13, 3, "w")
    for i in range(9):
        s = i / 8
        x, y = 12 - i * 1.0, 2 + s * s * 5
        cv.put(x, y, "W")
        cv.put(x, y + 1, "p" if 2 <= i <= 6 else "B")
    cv.outline()
    save(cv, "part_scythe.png")
    # Fêmur Pesado
    cv = Canvas(17, 11)
    cv.rect(4, 4, 12, 6, "B")
    cv.line(4, 6, 12, 6, "b")
    for ex in (1, 13):
        cv.ellipse(ex + 1.5, 3.5, 1.8, 1.8, "B")
        cv.ellipse(ex + 1.5, 7, 1.8, 1.8, "B")
    cv.outline()
    save(cv, "part_femur.png")
    # Vértebras de Mariposa
    cv = Canvas(17, 15)
    for y in (2, 6, 10):
        cv.rect(6, y, 10, y + 2, "B")
        cv.put(10, y + 2, "b")
    for side in (-1, 1):
        cx = 8 + side * 4
        cv.line(cx, 6, cx + side * 3, 3, "b")
        cv.line(cx, 8, cx + side * 4, 8, "b")
        cv.put(cx + side * 3, 3, "p"); cv.put(cx + side * 4, 8, "p")
    cv.outline()
    save(cv, "part_moth.png")


def spell_pip():
    """Losango 5x5 das cargas de magia (a cor vem do jogo via modulate)."""
    im = Image.new("RGBA", (5, 5), (0, 0, 0, 0))
    cols = {"o": (20, 16, 24, 255), "W": (240, 236, 226, 255), "L": (200, 196, 190, 255)}
    for y, row in enumerate(["..o..", ".oWo.", "oWLWo", ".oLo.", "..o.."]):
        for x, c in enumerate(row):
            if c in cols:
                im.putpixel((x, y), cols[c])
    im.save(os.path.join(OUT, "pip.png"))


if __name__ == "__main__":
    spell_pip()
    part_icons()
    frame(24, 2, 2.6, "frame_bone.png")
    frame(16, 1, 1.6, "frame_slot.png")
    frame(16, 1, 1.6, "frame_slot_dim.png", light="b", shade="d", dark="G", knob_col="b")
    frame(16, 1, 1.6, "frame_slot_focus.png", light="W", shade="B", dark="b", knob_col="f", inner="e")
    frame(16, 1, 1.6, "frame_slot_gold.png", light="Q", shade="U", dark="U", knob_col="Q", inner="P")
    title_ornament()
    os.makedirs(OUT, exist_ok=True)
    vessel(); skull(); ribs(); spine(False); spine(True); arm(False); arm(True); bar()
    shutil.copy(os.path.join(OUT, "..", "world", "shard.png"), os.path.join(OUT, "shard.png"))
    names = ["vessel", "skull", "skull_broken", "rib", "rib_empty", "spine", "spine_broken", "arm", "arm_broken", "shard", "bar", "frame_bone", "frame_slot", "ornament"]
    imgs = [Image.open(os.path.join(OUT, n + ".png")) for n in names]
    prev = Image.new("RGBA", (sum(i.width + 6 for i in imgs), 40), (40, 40, 48, 255))
    x = 0
    for i in imgs:
        prev.paste(i, (x, 0), i); x += i.width + 6
    prev.resize((prev.width * 4, prev.height * 4), Image.NEAREST).save(os.path.join(os.path.dirname(__file__), "preview_hud.png"))
    print("ok")
