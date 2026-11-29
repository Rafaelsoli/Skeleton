"""Desenho do mapa "Ossuário" em código -> world/levels/ossuario.txt (+ prévia PNG).
Depois rode o montador no Godot para gerar a cena:
    godot --headless --path . -s tools/build_level.gd

Legenda do .txt (1 caractere = 1 tile de 16 px):
  #  pedra (colisão)          =  plataforma de madeira (atravessável por baixo)
  ^  espinhos                 G  túmulo (onde renasce)      D  boneco de treino
  c  vela                     R  costela (+1 vitalidade)
  f  Fêmur Pesado   m  Vértebras de Mariposa   a  Coluna Ágil
  v  Crânio do Vigia   h  Crânio Faminto   r  Crânio Reforçado   k  Crânio do Rei Caído
  S  Foice do Ceifador (lendária)
Distâncias úteis: pulo ~4,5 tiles de altura; pulo duplo ~8; pulo na horizontal ~5,5 (com dash ~10).
"""
import os

W, H = 150, 34
g = [["." for _ in range(W)] for _ in range(H)]


def fill(x0, y0, x1, y1, ch="#"):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            g[y][x] = ch


def put(x, y, ch):
    g[y][x] = ch


# bordas
fill(0, 0, W - 1, 1)
fill(0, 0, 0, H - 1)
fill(W - 1, 0, W - 1, H - 1)

# A) Cemitério (x 1-27): onde tudo começa
fill(1, 26, 27, H - 1)
fill(7, 2, 9, 4); fill(19, 2, 20, 5)            # estalactites
fill(15, 22, 18, 25)                            # rocha com a costela em cima
put(16, 21, "R")
put(5, 25, "G")
put(3, 25, "c"); put(9, 25, "c")

# B) Treino (x 28-45): degrau para baixo, boneco e o fêmur num pedestal
fill(28, 28, 45, H - 1)
put(35, 27, "D")
fill(41, 26, 42, 27); put(41, 25, "f")
put(39, 27, "c")

# B2) Rota alta na caverna: plataformas até uma prateleira que só o pulo duplo alcança
fill(30, 2, 31, 7); fill(40, 2, 43, 6); fill(56, 2, 59, 4)      # mais estalactites
fill(30, 23, 33, 23, "="); fill(36, 19, 39, 19, "=")
fill(42, 13, 48, 14)                                           # prateleira de pedra
put(45, 12, "R"); put(47, 12, "c"); put(43, 12, "c")

# C) Fosso de espinhos (x 46-55) com um pilar seguro no meio
fill(46, 31, 55, H - 1)
for x in range(46, 56):
    put(x, 30, "^")
fill(50, 28, 51, 30)

# D) Altar da mariposa e base do poço (x 56-84)
fill(56, 28, 84, H - 1)
fill(62, 27, 64, 27); put(63, 26, "m")
put(60, 27, "c"); put(66, 27, "c")
fill(68, 2, 69, 21)                             # parede esquerda do poço (entrada embaixo)

# E) Poço vertical (x 70-84): plataformas a cada 4 tiles
fill(71, 24, 74, 24, "="); fill(79, 20, 82, 20, "=")
fill(71, 16, 74, 16, "="); fill(79, 12, 82, 12, "=")
put(72, 15, "a")

# F) Corredor de cima (x 85-119)
fill(85, 10, 119, H - 1)
fill(85, 2, 99, 2)                              # teto um pouco mais baixo no começo
for x in range(92, 95):
    put(x, 9, "^")
put(98, 9, "v")
put(101, 9, "c")
fill(105, 4, 108, 4, "=")                       # beiral alto: só com pulo duplo
put(106, 3, "k")
put(112, 9, "h")
put(116, 9, "c")

# G) Descida para o santuário (x 120-148)
fill(120, 26, W - 2, H - 1)
fill(121, 14, 124, 14, "="); fill(126, 18, 129, 18, "="); fill(121, 22, 124, 22, "=")
put(127, 17, "r")

# H) Santuário da foice
put(128, 25, "D")
for x in range(131, 134):
    put(x, 25, "^")
fill(138, 24, 142, 25)
put(140, 23, "S")
put(136, 25, "c"); put(144, 25, "c"); put(138, 23, "c"); put(142, 23, "c")

# regiões (nome, x0, y0, x1, y1 em tiles) — aparecem no mapa e como título ao descobrir
REGIONS = [
    ("Cemitério", 1, 2, 27, 32),
    ("Caverna dos Ecos", 28, 2, 55, 24),
    ("Campo de Treino", 28, 25, 45, 32),
    ("Fosso dos Espinhos", 46, 25, 55, 32),
    ("Altar da Mariposa", 56, 2, 69, 32),
    ("Poço das Vértebras", 70, 2, 84, 32),
    ("Corredor do Rei", 85, 2, 119, 9),
    ("Santuário da Foice", 120, 2, 148, 32),
]

# grava
here = os.path.dirname(__file__)
import json
with open(os.path.join(here, "ossuario_regions.json"), "w", encoding="utf-8") as f:
    json.dump([{"name": n, "rect": [x0, y0, x1 - x0 + 1, y1 - y0 + 1]} for n, x0, y0, x1, y1 in REGIONS], f, ensure_ascii=False, indent=1)
with open(os.path.join(here, "ossuario.txt"), "w") as f:
    f.write("\n".join("".join(r) for r in g) + "\n")

try:
    from PIL import Image
    colors = {"#": (70, 64, 80), "=": (120, 86, 56), "^": (230, 220, 200), ".": (14, 12, 18)}
    img = Image.new("RGB", (W, H))
    for y in range(H):
        for x in range(W):
            img.putpixel((x, y), colors.get(g[y][x], (230, 80, 60)))
    img.resize((W * 6, H * 6), Image.NEAREST).save(os.path.join(here, "ossuario_preview.png"))
except ImportError:
    pass
print("ok")
