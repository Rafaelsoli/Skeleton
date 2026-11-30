"""Arte do Cemitério (área inicial) e dos pontos de salvamento.

art/cemetery/:
  tiles_earth.png / tiles_masonry.png  atlas 8x4 de 16 px no MESMO arranjo do tiles.png da caverna
      linha 0: topo-esq, topo, topo var., topo-dir, topo isolado, (var. extras)
      linha 1: parede-esq, miolo, miolo var., parede-dir, miolo var. 2, miolo var. 3, pilar, miolo escuro
      linha 2: teto-esq, teto, teto var., teto-dir, -, -, base do pilar, bloco isolado
      linha 3 (sem colisão): fundo, fundo var., enfeites (3), detalhe de chão, detalhe de chão 2, pendurado
  coffin_back.png (2 quadros: fechado/aberto), coffin_front.png, campfire.png (4 acesa + 1 apagada)
  tombstones.png (6 variações 16x24), tree_big.png, tree_small.png, fence.png, door.png, angel.png,
  lantern.png, shovel.png, crow.png (6 quadros: 2 parado, 4 voando), bell.png, window.png, gate.png
  sky.png, hills.png, treeline.png, fog.png  (parallax de fora)
Uso:  python art/tools/make_cemetery.py
"""
import math
import os
import random

from PIL import Image, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "cemetery")
T = 16

OUTL = (16, 13, 20)
# terra e grama (noite)
DIRT_D = (38, 29, 30)
DIRT = (54, 41, 40)
DIRT_L = (72, 56, 50)
ROOT = (86, 66, 52)
GRASS_D = (34, 52, 50)
GRASS = (50, 76, 64)
GRASS_L = (78, 108, 82)
MOSS = (62, 88, 62)
# pedra lavrada
MAS_D = (50, 50, 64)
MAS = (70, 70, 86)
MAS_L = (96, 96, 112)
MAS_H = (124, 124, 138)
MORT = (34, 32, 44)
# outros
BONE = (214, 204, 182)
BONE_S = (160, 148, 126)
WOOD = (92, 64, 44)
WOOD_D = (60, 42, 30)
WOOD_L = (122, 88, 58)
IRON = (40, 38, 48)
IRON_L = (70, 68, 82)
GOLD = (220, 178, 90)
GOLD_D = (150, 110, 52)
VELVET = (120, 24, 34)
VELVET_D = (76, 14, 24)
HOLE = (10, 8, 12)


def img(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def px(im, x, y, c, a=255):
    x, y = int(round(x)), int(round(y))
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), (c[0], c[1], c[2], a))


def rect(im, x0, y0, x1, y1, c, a=255):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            px(im, x, y, c, a)


def outline(im):
    """Contorno escuro em volta dos pixels opacos (estilo do resto do jogo)."""
    src = im.copy()
    for y in range(im.height):
        for x in range(im.width):
            if src.getpixel((x, y))[3] > 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                xx, yy = x + dx, y + dy
                if 0 <= xx < im.width and 0 <= yy < im.height and src.getpixel((xx, yy))[3] > 200:
                    im.putpixel((x, y), OUTL + (255,))
                    break
    return im


# =================== TILES ===================

def earth_fill(im, seed, dark=False):
    r = random.Random(seed)
    for y in range(T):
        for x in range(T):
            n = r.random()
            c = DIRT_D if n < 0.2 else (DIRT_L if n > 0.93 else DIRT)
            if dark:
                c = DIRT_D if n < 0.55 else DIRT
            px(im, x, y, c)
    for _ in range(2):   # pedrinhas
        x, y = r.randint(1, 13), r.randint(3, 13)
        px(im, x, y, DIRT_L); px(im, x + 1, y, DIRT_L); px(im, x, y + 1, DIRT_D)


def grass_top(im, seed, left=False, right=False):
    r = random.Random(seed)
    for x in range(T):
        h = 3 + (1 if r.random() < 0.4 else 0)
        for y in range(h):
            px(im, x, y, GRASS_L if y == 0 else (GRASS if y < h - 1 else GRASS_D))
        if r.random() < 0.3:
            px(im, x, h, GRASS_D)
    for x in range(0, T, 4):
        px(im, x + r.randint(0, 2), 0, (104, 136, 100))
    if left:
        for y in range(T):
            px(im, 0, y, OUTL)
            px(im, 1, y, GRASS if y < 4 else DIRT_L)
    if right:
        for y in range(T):
            px(im, T - 1, y, OUTL)
            px(im, T - 2, y, GRASS_D if y < 4 else DIRT_D)


def side(im, left, right, light, dark):
    if left:
        for y in range(T):
            px(im, 0, y, OUTL); px(im, 1, y, light)
    if right:
        for y in range(T):
            px(im, T - 1, y, OUTL); px(im, T - 2, y, dark)


def bottom(im, left, right, light, dark):
    for x in range(T):
        px(im, x, T - 1, OUTL); px(im, x, T - 2, dark)
    side(im, left, right, light, dark)


def buried_bone(im, x, y):
    for i in range(5):
        px(im, x + i, y, BONE_S)
    px(im, x - 1, y - 1, BONE_S); px(im, x - 1, y + 1, BONE_S)
    px(im, x + 5, y - 1, BONE_S); px(im, x + 5, y + 1, BONE_S)


def roots(im, seed, hanging=False):
    r = random.Random(seed)
    for _ in range(2):
        x = r.randint(2, 13)
        y0 = 0 if hanging else r.randint(2, 8)
        for k in range(r.randint(4, 9)):
            px(im, x, y0 + k, ROOT)
            if r.random() < 0.3:
                x += r.choice((-1, 1))


def tiles_earth():
    sheet = img(T * 8, T * 4)

    def put(c, r_, im):
        sheet.paste(im, (c * T, r_ * T), im)

    for col, (l, r_, seed) in enumerate([(True, False, 1), (False, False, 2), (False, False, 3), (False, True, 4),
                                          (True, True, 5), (False, False, 6), (False, False, 7), (False, False, 8)]):
        im = img(T, T); earth_fill(im, seed); grass_top(im, seed + 50, l, r_)
        if col == 2:
            px(im, 6, 5, BONE_S); px(im, 7, 5, BONE_S); px(im, 8, 6, BONE_S)
        put(col, 0, im)
    specs = ["l", "", "bone", "r", "roots", "stone", "pillar", "dark"]
    for col, kind in enumerate(specs):
        im = img(T, T); earth_fill(im, 20 + col, dark=kind == "dark")
        if kind == "l":
            side(im, True, False, DIRT_L, DIRT_D)
        elif kind == "r":
            side(im, False, True, DIRT_L, DIRT_D)
        elif kind == "bone":
            buried_bone(im, 5, 8)
        elif kind == "roots":
            roots(im, 33)
        elif kind == "stone":
            rect(im, 4, 6, 9, 10, (78, 76, 88)); rect(im, 5, 6, 8, 7, (100, 98, 110))
        elif kind == "pillar":
            side(im, True, True, DIRT_L, DIRT_D)
        put(col, 1, im)
    for col, (l, r_) in enumerate([(True, False), (False, False), (False, False), (False, True)]):
        im = img(T, T); earth_fill(im, 40 + col); bottom(im, l, r_, DIRT_L, DIRT_D)
        if col == 2:
            roots(im, 41, hanging=False)
        put(col, 2, im)
    im = img(T, T); earth_fill(im, 46); bottom(im, True, True, DIRT_L, DIRT_D); put(6, 2, im)
    im = img(T, T); earth_fill(im, 47); grass_top(im, 48, True, True); bottom(im, True, True, DIRT_L, DIRT_D); put(7, 2, im)
    # linha 3: fundo de terra, enfeites
    for col, seed in ((0, 60), (1, 61)):
        im = img(T, T)
        r = random.Random(seed)
        for y in range(T):
            for x in range(T):
                px(im, x, y, (28, 22, 24) if r.random() < 0.7 else (36, 28, 30))
        if col == 1:
            roots(im, 62)
        put(col, 3, im)
    im = img(T, T)   # coroa de flores murchas
    for k in range(6):
        a = k / 6 * math.tau
        px(im, 8 + math.cos(a) * 3, 11 + math.sin(a) * 2, (132, 60, 72))
    px(im, 8, 9, (170, 80, 90))
    put(2, 3, im)
    im = img(T, T)   # vaso com flor
    rect(im, 6, 11, 9, 15, (90, 88, 100)); px(im, 7, 9, (160, 70, 90)); px(im, 8, 8, (190, 90, 110)); px(im, 7, 10, GRASS)
    put(3, 3, im)
    im = img(T, T)   # tufo de grama alta (detalhe de chão)
    r = random.Random(70)
    for x in range(2, 14):
        h = r.randint(2, 6)
        for y in range(h):
            px(im, x, 15 - y, GRASS_L if y == h - 1 else GRASS)
    put(4, 3, im)
    im = img(T, T)   # florzinhas + ossinho no chão
    for x, h in ((3, 4), (6, 3), (11, 5)):
        for y in range(h):
            px(im, x, 15 - y, GRASS)
        px(im, x, 15 - h, (190, 180, 210))
    px(im, 8, 15, BONE_S); px(im, 9, 15, BONE); px(im, 10, 15, BONE_S)
    put(5, 3, im)
    im = img(T, T); roots(im, 80, hanging=True); roots(im, 81, hanging=True); put(6, 3, im)
    im = img(T, T)   # musgo pendurado
    for x in range(3, 13):
        for y in range(random.Random(x).randint(1, 5)):
            px(im, x, y, MOSS)
    put(7, 3, im)
    sheet.save(os.path.join(OUT, "tiles_earth.png"))
    return sheet


def bricks(im, seed, light=MAS_L, base=MAS, dark=MAS_D, mortar=MORT, moss=0.0):
    r = random.Random(seed)
    for y in range(T):
        for x in range(T):
            n = r.random()
            px(im, x, y, dark if n < 0.15 else (light if n > 0.9 else base))
    for y in (0, 5, 10, 15):
        for x in range(T):
            px(im, x, y, mortar)
    for row, y0 in enumerate((1, 6, 11)):
        off = (row % 2) * 4
        for x in range(off, T, 8):
            for y in range(y0, y0 + 4):
                px(im, x, y, mortar)
        for x in range(T):
            px(im, x, y0, light if r.random() < 0.5 else base)
    if moss:
        for x in range(T):
            if r.random() < moss:
                for y in range(r.randint(1, 3)):
                    px(im, x, y, MOSS)


def cornice(im, left=False, right=False):
    for x in range(T):
        px(im, x, 0, MAS_H); px(im, x, 1, MAS_L); px(im, x, 2, MAS_L); px(im, x, 3, MAS_D); px(im, x, 4, MORT)
    for x in range(1, T, 4):
        px(im, x, 3, MORT)
    if left:
        for y in range(T):
            px(im, 0, y, OUTL); px(im, 1, y, MAS_H if y < 3 else MAS_L)
    if right:
        for y in range(T):
            px(im, T - 1, y, OUTL); px(im, T - 2, y, MAS_D)


def tiles_masonry():
    sheet = img(T * 8, T * 4)

    def put(c, r_, im):
        sheet.paste(im, (c * T, r_ * T), im)

    for col, (l, r_) in enumerate([(True, False), (False, False), (False, False), (False, True), (True, True),
                                   (False, False), (False, False), (False, False)]):
        im = img(T, T); bricks(im, 100 + col, moss=0.25 if col in (2, 5) else 0.0); cornice(im, l, r_)
        if col in (2, 5):
            for x in range(T):
                if random.Random(x + col).random() < 0.4:
                    px(im, x, 0, MOSS)
        put(col, 0, im)
    for col, kind in enumerate(["l", "", "moss", "r", "crack", "skull", "pillar", "dark"]):
        im = img(T, T); bricks(im, 120 + col, moss=0.3 if kind == "moss" else 0.0)
        if kind == "l":
            side(im, True, False, MAS_L, MAS_D)
        elif kind == "r":
            side(im, False, True, MAS_L, MAS_D)
        elif kind == "crack":
            for i in range(9):
                px(im, 3 + i, 2 + int(i * 1.2), MORT)
        elif kind == "skull":   # placa com caveira em relevo
            rect(im, 4, 4, 11, 11, MAS_L); rect(im, 5, 5, 10, 10, MAS)
            rect(im, 6, 6, 9, 8, MAS_H); px(im, 6, 7, MORT); px(im, 9, 7, MORT); px(im, 7, 9, MAS_H); px(im, 8, 9, MAS_H)
        elif kind == "pillar":
            side(im, True, True, MAS_L, MAS_D)
        elif kind == "dark":
            bricks(im, 130, MAS, MAS_D, (40, 40, 52))
        put(col, 1, im)
    for col, (l, r_) in enumerate([(True, False), (False, False), (False, False), (False, True)]):
        im = img(T, T); bricks(im, 140 + col); bottom(im, l, r_, MAS_L, MAS_D); put(col, 2, im)
    im = img(T, T); bricks(im, 146); bottom(im, True, True, MAS_L, MAS_D); put(6, 2, im)
    im = img(T, T); bricks(im, 147); cornice(im, True, True); bottom(im, True, True, MAS_L, MAS_D); put(7, 2, im)
    # linha 3: parede de fundo (escura), arco, hera, teia, pilastra
    for col, seed in ((0, 160), (1, 161)):
        im = img(T, T); bricks(im, seed, (52, 50, 64), (42, 40, 54), (34, 32, 44), (24, 22, 32), moss=0.1 if col else 0.0)
        put(col, 3, im)
    im = img(T, T); bricks(im, 162, (52, 50, 64), (42, 40, 54), (34, 32, 44), (24, 22, 32))   # nicho com vela apagada
    rect(im, 4, 4, 11, 14, HOLE); rect(im, 7, 9, 8, 14, BONE_S)
    put(2, 3, im)
    im = img(T, T); bricks(im, 163, (52, 50, 64), (42, 40, 54), (34, 32, 44), (24, 22, 32))   # hera
    for x in (3, 4, 9, 10, 11):
        for y in range(random.Random(x * 7).randint(6, 16)):
            px(im, x + (y // 4) % 2, y, MOSS if (x + y) % 3 else GRASS_L)
    put(3, 3, im)
    im = img(T, T)   # entulho (detalhe de chão)
    for x, y, c in [(3, 14, MAS), (4, 14, MAS_L), (5, 15, MAS_D), (8, 13, MAS), (9, 13, MAS_L), (9, 14, MAS), (10, 14, MAS_D),
                    (12, 15, MAS_L), (13, 15, MAS)]:
        px(im, x, y, c)
    put(4, 3, im)
    im = img(T, T)   # caveira caída
    for x, y in [(6, 12), (7, 12), (8, 12), (5, 13), (6, 13), (7, 13), (8, 13), (9, 13), (5, 14), (7, 14), (9, 14), (6, 15), (8, 15)]:
        px(im, x, y, BONE)
    px(im, 6, 14, HOLE); px(im, 8, 14, HOLE)
    put(5, 3, im)
    im = img(T, T)   # teia (pendurado no teto)
    for k in range(12):
        px(im, k, k // 2, (150, 150, 165), 140); px(im, 15 - k, k // 2, (150, 150, 165), 140)
    for k in range(3, 13):
        px(im, k, 3, (150, 150, 165), 110)
    put(6, 3, im)
    im = img(T, T); bricks(im, 165, (52, 50, 64), (42, 40, 54), (34, 32, 44), (24, 22, 32))  # pilastra no fundo
    rect(im, 5, 0, 10, 15, (58, 56, 70)); rect(im, 5, 0, 5, 15, (72, 70, 84)); rect(im, 10, 0, 10, 15, (40, 38, 50))
    put(7, 3, im)
    sheet.save(os.path.join(OUT, "tiles_masonry.png"))
    return sheet


# =================== CAIXÃO E FOGUEIRA ===================

def coffin():
    """Caixão deitado (vista lateral). Origem: chão no centro embaixo (44x28, pés em y=27).
    Atrás: tampa encostada (aberto) ou fechada; na frente: tábua lateral com alças de bronze."""
    W, H = 44, 28
    back = img(W * 2, H)
    for f in range(2):
        im = img(W, H)
        if f == 0:   # fechado: tampa em cima (com cruz de bronze)
            rect(im, 4, 13, 41, 15, WOOD_L)
            rect(im, 3, 16, 41, 17, WOOD)
            for x in range(4, 42, 6):
                px(im, x, 14, WOOD)
            rect(im, 33, 13, 33, 15, GOLD); rect(im, 31, 14, 35, 14, GOLD)
        else:        # aberto: forro de veludo e a tampa encostada atrás
            for k in range(34):   # tampa inclinada
                x = 6 + k
                y0 = 13 - int(k * 0.32)
                for y in range(y0 - 3, y0 + 1):
                    px(im, x, y, WOOD_L if y == y0 - 3 else WOOD)
            rect(im, 30, 4, 30, 6, GOLD_D); rect(im, 29, 5, 31, 5, GOLD_D)
            rect(im, 4, 14, 41, 17, VELVET_D)
            rect(im, 5, 15, 40, 16, VELVET)
            rect(im, 34, 14, 39, 16, (200, 190, 190))   # travesseiro
        outline(im)
        back.paste(im, (f * W, 0), im)
    back.save(os.path.join(OUT, "coffin_back.png"))

    front = img(W, H)
    # tábua lateral, mais alta na cabeceira (direita)
    for x in range(2, 42):
        top = 18 if x < 30 else 17
        for y in range(top, 27):
            c = WOOD if (y - top) % 4 else WOOD_L
            if x in (2, 41) or y == 26:
                c = WOOD_D
            px(front, x, y, c)
    for x in range(3, 41):
        px(front, x, 18 if x < 30 else 17, WOOD_L)
    for hx in (10, 24):   # alças
        rect(front, hx, 21, hx + 3, 21, GOLD); px(front, hx, 22, GOLD_D); px(front, hx + 3, 22, GOLD_D)
    rect(front, 35, 19, 35, 24, GOLD); rect(front, 33, 21, 37, 21, GOLD)   # cruz da cabeceira
    outline(front)
    front.save(os.path.join(OUT, "coffin_front.png"))


def campfire():
    """Fogueira de ossos e lenha: 4 quadros acesos + 1 apagado (20x24, base em y=23)."""
    W, H = 20, 24
    sheet = img(W * 5, H)
    r = random.Random(5)
    for f in range(5):
        im = img(W, H)
        # pedras em volta
        for x, c in [(2, (90, 88, 100)), (3, (110, 108, 120)), (16, (90, 88, 100)), (17, (70, 68, 80))]:
            rect(im, x, 21, x, 23, c)
        for x in range(4, 16):
            px(im, x, 23, (70, 68, 80))
        # lenha cruzada + fêmur
        for k in range(12):
            px(im, 4 + k, 22 - k // 4, WOOD); px(im, 4 + k, 21 - k // 4, WOOD_L if f < 4 else (40, 34, 34))
            px(im, 15 - k, 22 - k // 4, WOOD_D); px(im, 15 - k, 21 - k // 4, WOOD if f < 4 else (34, 30, 30))
        rect(im, 6, 22, 13, 22, BONE_S); px(im, 5, 21, BONE); px(im, 14, 21, BONE)
        if f < 4:
            # chama: camadas (fora vermelho -> amarelo -> branco no miolo)
            ph = f * 1.6
            for y in range(4, 21):
                t = (20 - y) / 16
                w = (1 - t) * 5.5 + 0.6
                sway = math.sin(ph + y * 0.5) * t * 2.2
                cx = 10 + sway
                for x in range(int(cx - w), int(cx + w) + 1):
                    d = abs(x - cx) / max(w, 0.1)
                    if d > 1:
                        continue
                    if t > 0.85 and r.random() < 0.5:
                        continue
                    c = (226, 70, 44) if d > 0.65 or t > 0.7 else ((255, 160, 70) if d > 0.3 or t > 0.45 else (255, 236, 170))
                    px(im, x, y, c)
            # faíscas
            for k in range(2):
                px(im, 10 + r.randint(-5, 5), r.randint(0, 6), (255, 200, 120))
        else:
            for k in range(3):   # fumaça fininha
                px(im, 9 + k % 2, 14 - k * 3, (110, 104, 116), 150)
        sheet.paste(im, (f * W, 0), im)
    sheet.save(os.path.join(OUT, "campfire.png"))


# =================== ENFEITES ===================

def tombstones():
    """6 lápides 16x24 (base em y=23): arredondada, cruz, cruz céltica, quebrada, obelisco, torta com musgo."""
    sheet = img(16 * 6, 24)
    stone, light, dark = (104, 104, 118), (134, 134, 148), (74, 74, 88)
    for f in range(6):
        im = img(16, 24)
        if f in (0, 5):
            for y in range(8, 24):
                for x in range(3, 13):
                    if y < 11 and (x - 7.5) ** 2 + (y - 11) ** 2 > 22:
                        continue
                    px(im, x, y, light if x == 3 or y == 8 else (dark if x == 12 else stone))
            rect(im, 6, 13, 9, 13, dark); rect(im, 5, 15, 10, 15, dark); rect(im, 6, 17, 9, 17, dark)   # inscrição
            if f == 5:
                im = im.rotate(-8, resample=Image.NEAREST, center=(8, 23))
                for x in range(3, 13):
                    for y in range(random.Random(x).randint(0, 3)):
                        px(im, x, 22 - y, MOSS)
        elif f == 1:
            rect(im, 7, 4, 9, 23, stone); rect(im, 3, 9, 13, 11, stone)
            rect(im, 7, 4, 7, 23, light); rect(im, 3, 9, 13, 9, light); rect(im, 9, 12, 9, 23, dark)
        elif f == 2:
            rect(im, 7, 3, 9, 23, stone); rect(im, 3, 8, 13, 10, stone)
            for k in range(20):
                a = k / 20 * math.tau
                px(im, 8 + math.cos(a) * 3.5, 9 + math.sin(a) * 3.5, light)
            rect(im, 7, 3, 7, 23, light)
        elif f == 3:
            for y in range(12, 24):
                for x in range(3, 13):
                    if y < 15 and x > 12 - (15 - y) * 2:
                        continue
                    px(im, x, y, stone if x > 3 else light)
            px(im, 9, 21, stone); px(im, 11, 22, dark)   # caco caído
        elif f == 4:
            for y in range(2, 24):
                w = 1 + (y - 2) * 0.12
                for x in range(int(8 - w - 1), int(8 + w + 1) + 1):
                    px(im, x, y, light if x < 8 - w else stone)
            rect(im, 4, 20, 12, 23, dark); rect(im, 4, 20, 12, 20, light)
        rect(im, 2, 23, 13, 23, (60, 52, 48))   # terra na base
        outline(im)
        sheet.paste(im, (f * 16, 0), im)
    sheet.save(os.path.join(OUT, "tombstones.png"))


def dead_tree(w, h, seed, name, trunk_w=5):
    """Árvore seca: tronco grosso e copa de galhos retorcidos abrindo para os dois lados."""
    im = img(w, h)
    r = random.Random(seed)
    bark, bark_d, bark_l = (58, 48, 54), (40, 32, 38), (80, 68, 74)

    def branch(x, y, ang, length, width, depth):
        steps = max(int(length), 1)
        for i in range(steps):
            x += math.cos(ang); y -= math.sin(ang)
            ang += r.uniform(-0.06, 0.06)
            # galhos tendem a voltar para cima (mas não demais)
            ang += (math.pi / 2 - ang) * 0.015
            ww = max(1.0, width * (1 - i / steps * 0.45))
            for k in range(-int(ww // 2), int(ww // 2) + 1):
                ox, oy = math.sin(ang) * k, math.cos(ang) * k
                c = bark_l if k < 0 else (bark_d if k > 0 else bark)
                px(im, x + ox, y + oy, c)
        if depth <= 0 or length < 4:
            return x, y
        spread = r.uniform(0.45, 0.8)
        branch(x, y, ang + spread, length * r.uniform(0.6, 0.78), width * 0.62, depth - 1)
        branch(x, y, ang - spread * r.uniform(0.8, 1.2), length * r.uniform(0.6, 0.78), width * 0.62, depth - 1)
        if depth >= 3 and r.random() < 0.5:
            branch(x, y, ang + r.uniform(-0.15, 0.15), length * 0.5, width * 0.5, depth - 2)
        return x, y

    for s in (-1, 1):   # raízes
        for k in range(10):
            px(im, w / 2 + s * (trunk_w / 2 + k), h - 1 - (3 - k // 3), bark_d)
            px(im, w / 2 + s * (trunk_w / 2 + k), h - 1, bark_d)
    trunk = h * 0.36
    top = branch(w / 2, h - 1, math.pi / 2, trunk, trunk_w, 0)
    for a, L in ((math.pi / 2 + 0.6, h * 0.2), (math.pi / 2 - 0.55, h * 0.21), (math.pi / 2 + 0.05, h * 0.17)):
        branch(top[0], top[1], a, L, trunk_w * 0.7, 3)
    # um galho baixo de lado (onde o corvo pousa)
    branch(w / 2, h - 1 - trunk * 0.55, math.pi / 2 - 1.1, h * 0.2, trunk_w * 0.45, 2)
    outline(im)
    im.save(os.path.join(OUT, name))


def fence():
    """Grade de ferro: quadro 0 trecho (16x20), quadro 1 pilar de pedra."""
    sheet = img(32, 20)
    im = img(16, 20)
    for x in (1, 5, 9, 13):
        rect(im, x, 4, x, 19, IRON_L if x == 1 else IRON)
        px(im, x, 3, IRON_L); px(im, x - 1, 4, IRON); px(im, x + 1, 4, IRON)
    rect(im, 0, 7, 15, 7, IRON_L); rect(im, 0, 16, 15, 16, IRON)
    sheet.paste(im, (0, 0), im)
    im = img(16, 20)
    rect(im, 4, 3, 11, 19, (96, 96, 110)); rect(im, 3, 2, 12, 3, (124, 124, 138)); rect(im, 4, 4, 4, 19, (120, 120, 134))
    rect(im, 6, 0, 9, 1, (124, 124, 138))
    outline(im)
    sheet.paste(im, (16, 0), im)
    sheet.save(os.path.join(OUT, "fence.png"))


def door():
    """Portal de mausoléu (32x40): arco de pedra e porta de ferro fechada."""
    im = img(32, 40)
    for y in range(4, 40):
        for x in range(2, 30):
            if y < 14 and (x - 15.5) ** 2 + (y - 14) ** 2 > 13.5 ** 2:
                continue
            px(im, x, y, MAS_L if x < 6 else (MAS if x < 26 else MAS_D))
    for y in range(9, 40):
        for x in range(7, 25):
            if y < 17 and (x - 15.5) ** 2 + (y - 17) ** 2 > 8.5 ** 2:
                continue
            px(im, x, y, IRON if (x - 7) % 4 else IRON_L)
    rect(im, 15, 12, 16, 39, OUTL)
    px(im, 13, 26, GOLD); px(im, 18, 26, GOLD)
    rect(im, 12, 1, 19, 3, MAS_H); rect(im, 15, 0, 16, 0, MAS_H)
    outline(im)
    im.save(os.path.join(OUT, "door.png"))


def angel():
    """Estátua de anjo chorando (24x40, base em y=39)."""
    im = img(24, 40)
    st, lt, dk = (112, 112, 126), (140, 140, 154), (80, 80, 94)
    rect(im, 5, 33, 18, 39, dk); rect(im, 4, 32, 19, 32, lt)       # pedestal
    for y in range(14, 32):                                           # túnica
        w = 3 + (y - 14) * 0.25
        rect(im, int(12 - w), y, int(12 + w), y, st)
        px(im, int(12 - w), y, lt)
    for k in range(14):                                               # asas recolhidas
        for s in (-1, 1):
            x = 12 + s * (5 + k * 0.35)
            for y in range(8 + k // 2, 18 + k):
                px(im, x, y, lt if s < 0 else dk)
    for y in range(7, 13):                                            # cabeça baixa
        for x in range(10, 15):
            if (x - 12) ** 2 + (y - 10) ** 2 <= 6:
                px(im, x, y, lt)
    rect(im, 10, 12, 14, 15, st)                                      # mãos no rosto
    outline(im)
    im.save(os.path.join(OUT, "angel.png"))


def lantern():
    """Poste com lanterna (12x44, base em y=43); a luz vem do jogo."""
    im = img(12, 44)
    rect(im, 5, 10, 6, 43, IRON); rect(im, 5, 10, 5, 43, IRON_L)
    rect(im, 3, 41, 8, 43, IRON)
    rect(im, 2, 2, 9, 3, IRON_L); rect(im, 3, 4, 8, 9, (255, 200, 120)); rect(im, 3, 4, 3, 9, IRON); rect(im, 8, 4, 8, 9, IRON)
    rect(im, 5, 5, 6, 8, (255, 240, 190)); rect(im, 2, 9, 9, 10, IRON_L); rect(im, 5, 0, 6, 1, IRON_L)
    outline(im)
    im.save(os.path.join(OUT, "lantern.png"))


def shovel():
    """Monte de terra recém-cavada com uma pá fincada (32x24)."""
    im = img(32, 24)
    for y in range(14, 24):
        w = (y - 14) * 1.6 + 3
        rect(im, int(16 - w), y, int(16 + w), y, DIRT if y > 16 else DIRT_L)
    for k in range(17):   # cabo
        px(im, 19 - k * 0.25, 2 + k, WOOD_L); px(im, 20 - k * 0.25, 2 + k, WOOD)
    rect(im, 13, 18, 19, 22, (120, 120, 134)); rect(im, 13, 18, 19, 18, (160, 160, 172))
    rect(im, 17, 1, 22, 2, WOOD_D)
    outline(im)
    im.save(os.path.join(OUT, "shovel.png"))


def crow():
    """Corvo 16x12: quadros 0-1 parado (bica), 2-5 voando (asas)."""
    sheet = img(16 * 6, 12)
    body, dark, eye = (30, 28, 38), (20, 18, 26), (210, 70, 60)
    for f in range(6):
        im = img(16, 12)
        if f < 2:
            rect(im, 5, 5, 10, 9, body); rect(im, 3, 7, 5, 8, dark)      # corpo e cauda
            hy = 3 if f == 0 else 5
            rect(im, 9, hy, 12, hy + 2, body); px(im, 11, hy + 1, eye)
            px(im, 13, hy + 1, (90, 84, 70)); px(im, 14 if f == 1 else 13, hy + 2 if f == 1 else hy + 1, (90, 84, 70))
            px(im, 7, 10, (90, 84, 70)); px(im, 9, 10, (90, 84, 70))
        else:
            rect(im, 5, 5, 10, 7, body); rect(im, 10, 4, 12, 6, body); px(im, 11, 5, eye); px(im, 13, 5, (90, 84, 70))
            rect(im, 3, 6, 4, 6, dark)
            wing = [-4, -1, 3, 0][f - 2]
            for k in range(6):
                px(im, 6 + k, 5 + wing * (1 - k / 6) * (-1 if wing < 0 else 1) * 0 + (wing if k < 4 else wing // 2), dark)
                px(im, 6 + k, 6 + (wing if k < 4 else wing // 2), body)
        sheet.paste(im, (f * 16, 0), im)
    sheet.save(os.path.join(OUT, "crow.png"))


def bell():
    """Sino de bronze 24x22 pendurado numa viga."""
    im = img(24, 22)
    rect(im, 0, 0, 23, 2, WOOD_D); rect(im, 0, 0, 23, 0, WOOD)
    rect(im, 11, 3, 12, 4, IRON)
    for y in range(5, 19):
        w = 3 + (y - 5) * 0.45 + (2 if y > 16 else 0)
        rect(im, int(12 - w), y, int(11 + w), y, (176, 132, 62))
        px(im, int(12 - w), y, (214, 172, 96))
        px(im, int(11 + w), y, (120, 86, 40))
    rect(im, 11, 19, 12, 21, IRON)
    outline(im)
    im.save(os.path.join(OUT, "bell.png"))


def window():
    """Vitral (24x40): arco com vidros coloridos (brilha com a luz da lua)."""
    im = img(24, 40)
    cols = [(110, 40, 60), (60, 70, 140), (150, 120, 50), (60, 110, 90), (120, 70, 150)]
    r = random.Random(9)
    for y in range(2, 40):
        for x in range(2, 22):
            if y < 12 and (x - 11.5) ** 2 + (y - 12) ** 2 > 10 ** 2:
                continue
            cell = ((x - 2) // 4, (y - 2) // 5)
            c = cols[(cell[0] * 3 + cell[1] * 2 + r.randint(0, 0)) % len(cols)]
            if (x - 2) % 4 == 0 or (y - 2) % 5 == 0:
                c = (30, 28, 36)
            px(im, x, y, c)
    for y in range(6, 34):   # cruz de chumbo no meio
        px(im, 11, y, (30, 28, 36)); px(im, 12, y, (30, 28, 36))
    rect(im, 6, 14, 17, 15, (30, 28, 36))
    outline(im)
    im.save(os.path.join(OUT, "window.png"))


def gate():
    """Arco do portão do cemitério (64x72, base em y=71): pilares de pedra e arco de ferro com cruz."""
    im = img(64, 72)
    for xs in (2, 52):
        rect(im, xs, 20, xs + 9, 71, MAS); rect(im, xs, 20, xs, 71, MAS_L); rect(im, xs + 9, 20, xs + 9, 71, MAS_D)
        rect(im, xs - 1, 17, xs + 10, 19, MAS_H)
        for y in range(24, 70, 6):
            rect(im, xs + 1, y, xs + 8, y, MORT)
        # caveira no topo
        rect(im, xs + 2, 11, xs + 7, 16, BONE); px(im, xs + 3, 13, HOLE); px(im, xs + 6, 13, HOLE); rect(im, xs + 3, 16, xs + 6, 16, BONE_S)
    for k in range(120):   # arco
        a = math.pi * k / 119
        x = 32 - math.cos(a) * 24
        y = 26 - math.sin(a) * 18
        px(im, x, y, IRON_L); px(im, x, y + 1, IRON)
    for k in range(80):
        a = math.pi * k / 79
        px(im, 32 - math.cos(a) * 20, 28 - math.sin(a) * 13, IRON)
    rect(im, 31, 0, 32, 9, IRON_L); rect(im, 28, 3, 35, 4, IRON_L)
    outline(im)
    im.save(os.path.join(OUT, "gate.png"))


# =================== PARALLAX DE FORA ===================

def sky():
    W, H = 480, 270
    im = img(W, H)
    top, bot = (14, 12, 30), (52, 46, 78)
    r = random.Random(3)
    for y in range(H):
        t = y / (H - 1)
        c = tuple(int(top[i] + (bot[i] - top[i]) * t ** 1.4) for i in range(3))
        for x in range(W):
            # dithering leve entre faixas (pixel art)
            d = ((x + y) % 2) * 2 - 1
            px(im, x, y, tuple(max(0, min(255, v + d)) for v in c))
    for _ in range(140):   # estrelas
        x, y = r.randint(0, W - 1), r.randint(0, 160)
        b = r.choice([120, 160, 200, 240])
        px(im, x, y, (b, b, min(255, b + 20)))
        if b == 240 and r.random() < 0.3:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                px(im, x + dx, y + dy, (120, 120, 150))
    # lua com halo
    mx, my, mr = 360, 64, 22
    for y in range(my - 70, my + 70):
        for x in range(mx - 70, mx + 70):
            d = math.hypot(x - mx, y - my)
            if d < mr:
                shade = 0.82 + 0.18 * ((x - mx) / mr)
                c = (int(236 * shade), int(228 * shade), int(206 * shade))
                for cx, cy, cr in ((352, 58, 5), (368, 72, 4), (358, 76, 3), (372, 54, 3)):
                    if math.hypot(x - cx, y - cy) < cr:
                        c = tuple(int(v * 0.86) for v in c)
                px(im, x, y, c)
            elif d < 70:
                a = (1 - (d - mr) / (70 - mr)) ** 2 * 0.35
                o = im.getpixel((x % W, y)) if 0 <= y < H else None
                if o:
                    px(im, x, y, tuple(int(o[i] + (180 - o[i]) * a) for i in range(3)))
    # nuvens finas
    for cy in (40, 92, 120):
        for x in range(W):
            n = math.sin(x * 0.02 + cy) * 0.5 + math.sin(x * 0.051 + cy * 2) * 0.5
            if n > 0.25:
                for y in range(cy, cy + int(2 + n * 4)):
                    o = im.getpixel((x, y))
                    px(im, x, y, tuple(min(255, o[i] + 16) for i in range(3)))
    im.save(os.path.join(OUT, "sky.png"))


def silhouette_layer(name, W, H, base_y, color, seed, items):
    """Camada de silhueta: colinas + objetos (igrejinha, árvores, cruzes)."""
    im = img(W, H)
    r = random.Random(seed)
    for x in range(W):
        h = base_y + math.sin(x / W * math.tau * 2 + seed) * 10 + math.sin(x / W * math.tau * 5 + seed * 3) * 4
        for y in range(int(h), H):
            px(im, x, y, color)
    for kind, x0 in items:
        ground = int(base_y + math.sin(x0 / W * math.tau * 2 + seed) * 10 + math.sin(x0 / W * math.tau * 5 + seed * 3) * 4)
        if kind == "church":
            rect(im, x0, ground - 34, x0 + 40, ground, color)
            for k in range(22):   # telhado
                rect(im, x0 - 2 + k, ground - 34 - k // 2 + 0, x0 + 42 - k, ground - 34 - k // 2, color)
            rect(im, x0 + 28, ground - 66, x0 + 40, ground - 34, color)   # torre
            for k in range(10):
                rect(im, x0 + 28 + k // 2, ground - 66 - k, x0 + 40 - k // 2, ground - 66 - k, color)
            rect(im, x0 + 33, ground - 84, x0 + 35, ground - 74, color); rect(im, x0 + 30, ground - 81, x0 + 38, ground - 79, color)
            rect(im, x0 + 8, ground - 24, x0 + 12, ground - 14, (180, 150, 90))   # janelinha acesa
        elif kind == "tree":
            hgt = r.randint(30, 55)
            def br(x, y, a, L, w, d):
                if d == 0:
                    return
                for i in range(int(L)):
                    x += math.cos(a); y -= math.sin(a)
                    for k in range(int(w)):
                        px(im, x + k, y, color)
                for j in range(2):
                    br(x, y, a + r.uniform(0.3, 0.8) * (1 if j else -1), L * 0.65, max(1, w - 1), d - 1)
            br(x0, ground, math.pi / 2, hgt * 0.45, 3, 4)
        elif kind == "cross":
            rect(im, x0, ground - 14, x0 + 1, ground, color); rect(im, x0 - 3, ground - 11, x0 + 4, ground - 10, color)
        elif kind == "stone":
            rect(im, x0, ground - 8, x0 + 5, ground, color); rect(im, x0 + 1, ground - 9, x0 + 4, ground - 9, color)
    im.save(os.path.join(OUT, name))


def fog():
    W, H = 512, 270
    im = img(W, H)
    for y in range(150, H):
        for x in range(W):
            n = (math.sin(x * 0.025 + y * 0.08) + math.sin(x * 0.011 - y * 0.05) * 0.8 + 1.8) / 3.6
            a = n * ((y - 150) / 120) ** 1.5 * 0.55
            if a > 0.04:
                px(im, x, y, (150, 150, 180), int(min(a, 1) * 255) // 24 * 24)
    im.save(os.path.join(OUT, "fog.png"))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    tiles_earth(); tiles_masonry()
    coffin(); campfire()
    tombstones(); dead_tree(96, 120, 7, "tree_big.png", 7); dead_tree(44, 64, 12, "tree_small.png", 4)
    fence(); door(); angel(); lantern(); shovel(); crow(); bell(); window(); gate()
    sky()
    silhouette_layer("hills.png", 512, 270, 196, (30, 28, 48), 2,
                     [("church", 120), ("tree", 40), ("tree", 300), ("tree", 430), ("cross", 210), ("cross", 236), ("cross", 380)])
    silhouette_layer("treeline.png", 512, 270, 226, (18, 16, 28), 5,
                     [("tree", 60), ("tree", 180), ("tree", 350), ("tree", 470), ("stone", 100), ("stone", 260), ("cross", 300), ("cross", 410), ("stone", 440)])
    fog()
    print("ok")
