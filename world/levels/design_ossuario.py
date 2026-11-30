"""Desenho do mapa em código -> world/levels/ossuario.txt (+ ossuario_back.txt, regiões e prévia PNG).
Depois rode o montador no Godot:  godot --headless --path . -- --build-level

O mapa tem duas partes lado a lado:
  x 0..199    CEMITÉRIO (área inicial, ao ar livre, à noite)
  x 200..349  OSSUÁRIO (cavernas; é o mapa antigo deslocado em +200)

Legenda do .txt (1 caractere = 1 tile de 16 px):
  #  pedra da caverna   %  terra com grama   B  pedra lavrada (mausoléus, capela)   (todos com colisão)
  =  plataforma de madeira (atravessável por baixo)        ^  espinhos / estacas
  G  túmulo (começo do jogo)   C  caixão com fogueira (salva e vira o ponto de renascer)
  R  ossada com costela (+1 vitalidade, rara)   D  boneco de treino   c  vela
  t  lápide   T  árvore seca grande   y  árvore seca pequena   F  grade de ferro   g  portão do cemitério
  d  porta de mausoléu   Y  anjo de pedra   L  poste com lanterna   K  corvo   p  pá e monte de terra
  V  vitral   b  sino (bata nele!)
  f  Fêmur Pesado   m  Vértebras de Mariposa   a  Coluna Ágil   v  Crânio do Vigia
  h  Crânio Faminto   r  Crânio Reforçado   k  Crânio do Rei Caído   S  Foice do Ceifador
ossuario_back.txt: parede de fundo (sem colisão)  ,  terra   -  tijolo   F  grade de ferro   (.  nada: o céu)

Física atual (pulo pesado): pulo ~4,5 tiles de altura (subir 3 é confortável), vão de ~3 tiles
correndo (com dash ~6), pulo duplo ~8 tiles de altura.
"""
import json
import os

CW = 200                 # largura do cemitério
OW = 150                 # largura do ossuário
W, H = CW + OW, 34
g = [["." for _ in range(W)] for _ in range(H)]
back = [["." for _ in range(W)] for _ in range(H)]


def fill(x0, y0, x1, y1, ch="#"):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            g[y][x] = ch


def bk(x0, y0, x1, y1, ch):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            back[y][x] = ch


def put(x, y, ch):
    g[y][x] = ch


# =====================================================================
# CEMITÉRIO (x 0..199) — chão em y=23 (o esqueleto pisa em cima da linha 23)
# =====================================================================
fill(0, 23, CW - 1, H - 1, "%")
fill(0, 4, 3, 22, "%")                               # barranco na ponta esquerda
put(2, 3, "K")

# A) Portão do Cemitério (x 4..28): começa no túmulo
put(9, 22, "G")
put(6, 22, "t"); put(12, 22, "t"); put(24, 22, "t"); put(27, 22, "t")
put(18, 22, "g")                                     # arco do portão
bk(4, 22, 14, 22, "F")                               # grade de ferro (atrás de tudo)
put(15, 22, "L")
put(21, 22, "y")
put(25, 21, "K")

# B) Covas Rasas (x 29..60): ondulado, uma cova aberta e o 1º caixão
fill(30, 21, 34, 22, "%")                            # montinho (2 de altura)
fill(38, 23, 39, 25, ".")                            # cova aberta (dá para sair pulando)
put(36, 22, "p")
for x in (29, 33, 41, 44, 47, 57, 59):
    put(x, 22 if g[23][x] == "%" and g[22][x] == "." else 20, "t")
put(45, 22, "T")
put(43, 22, "K"); put(48, 22, "K")
put(50, 22, "L")
put(53, 22, "C")                                     # caixão 1 (fogueira à direita)

# C) Colina dos Corvos (x 61..92): subida em degraus, árvore grande, anjo; túnel secreto embaixo
for x0, x1, top in [(61, 66, 21), (67, 70, 19), (71, 84, 17), (85, 86, 19)]:
    fill(x0, top, x1, 22, "%")
put(76, 16, "T")
put(73, 16, "K"); put(80, 16, "K"); put(83, 16, "K")
put(72, 16, "Y")
put(74, 16, "t"); put(79, 16, "t")
put(68, 18, "y")
# poço que desce para o túnel (no degrau de x 61..64) e o túnel das raízes
fill(63, 21, 64, 28, ".")
fill(62, 25, 86, 28, ".")
bk(63, 21, 64, 28, ","); bk(62, 24, 87, 29, ",")
put(70, 28, "c"); put(77, 28, "c")
put(82, 28, "R")                                     # costela rara escondida no túnel
# saída do túnel: uma ravina com degraus de terra (1 tile cada) subindo até o chão em x 92
for i, x in enumerate(range(87, 93)):
    fill(x, 23, x, 27 - i, ".")
    bk(x, 23, x, 27 - i, ",")
put(84, 28, "c")

# D) Valas Abertas (x 93..116): covas com estacas no fundo
for x0 in (96, 103, 110):
    fill(x0, 23, x0 + 1, 24, ".")
    bk(x0, 23, x0 + 1, 24, ",")
    put(x0, 24, "^"); put(x0 + 1, 24, "^")
put(99, 22, "p")
for x in (94, 100, 106, 108, 113, 115):
    put(x, 22, "t")
put(105, 22, "L")
bk(93, 22, 95, 22, "F")
put(101, 22, "K")

# E) Fileira dos Mausoléus (x 117..142): telhados formam uma rota por cima
fill(118, 20, 118, 22, "B"); fill(119, 18, 123, 22, "B")     # mausoléu 1 (com degrau)
fill(126, 15, 132, 22, "B")                                   # mausoléu 2 (alto)
fill(136, 17, 140, 22, "B")                                   # mausoléu 3
put(121, 22, "d"); put(129, 22, "d"); put(138, 22, "d")
put(121, 17, "Y"); put(138, 16, "Y")
put(129, 14, "K"); put(131, 14, "K")
put(125, 22, "t"); put(134, 22, "t"); put(142, 22, "t")
put(124, 22, "L")

# F) Capela em Ruínas (x 143..176): paredes, telhado quebrado, plataformas e a torre do sino
fill(143, 23, 176, 23, "B")                          # piso de pedra
fill(143, 9, 144, 18, "B")                           # parede esquerda (porta em y 19..22)
fill(175, 9, 176, 18, "B")                           # parede direita (porta em y 19..22)
fill(143, 9, 176, 10, "B")                           # telhado...
fill(159, 9, 164, 10, ".")                           # ...com um buraco
bk(145, 11, 174, 22, "-"); bk(159, 9, 164, 10, "-")
fill(146, 20, 149, 20, "="); fill(151, 17, 154, 17, "=")
fill(156, 14, 159, 14, "="); fill(161, 12, 163, 12, "=")
put(150, 22, "V"); put(170, 22, "V")
put(157, 22, "c"); put(160, 22, "c")
put(166, 22, "C")                                    # caixão 2 (na frente do altar)
# torre do sino (sobe do telhado)
fill(168, 0, 168, 8, "B"); fill(175, 0, 176, 8, "B")
fill(168, 7, 168, 8, ".")                            # porta da torre (vem pelo telhado)
fill(169, 0, 174, 0, "B")                            # teto da torre
bk(169, 1, 174, 8, "-")
fill(171, 6, 174, 6, "="); fill(169, 3, 171, 3, "=")
put(172, 1, "b")
put(166, 8, "K")

# G) Portão da Cripta (x 177..199): um mausoléu enterrado no morro com escada para baixo
put(179, 22, "t"); put(181, 22, "L"); put(178, 22, "K")
fill(183, 13, 199, 14, "B")                          # telhado
fill(183, 15, 183, 18, "B")                          # parede da frente (porta em y 19..22)
fill(184, 23, 199, 33, "B")                          # fundação
for x0, x1, floor in [(184, 187, 23), (188, 189, 24), (190, 191, 25), (192, 199, 26)]:
    fill(x0, 15, x1, floor - 1, ".")
bk(184, 15, 199, 25, "-")
put(186, 22, "c"); put(196, 25, "c")
for x in range(184, 200):                           # morro atrás/acima da cripta
    top = max(2, 12 - (x - 184))
    fill(x, top, x, 12, "%")

# =====================================================================
# OSSUÁRIO (x 200..349) — o mapa antigo com +200 em x
# =====================================================================
X = CW


def ofill(x0, y0, x1, y1, ch="#"):
    fill(x0 + X, y0, x1 + X, y1, ch)


def oput(x, y, ch):
    put(x + X, y, ch)


ofill(0, 0, OW - 1, 1)
ofill(0, 0, 0, H - 1)
ofill(OW - 1, 0, OW - 1, H - 1)
ofill(0, 22, 0, 25, ".")                             # passagem vinda da cripta

# A) Cripta de Entrada (x 1-27)
ofill(1, 26, 27, H - 1)
ofill(7, 2, 9, 4); ofill(19, 2, 20, 5)
ofill(15, 23, 18, 25)                                # rocha com a costela em cima (3 de altura)
oput(16, 22, "R")
oput(3, 25, "c"); oput(9, 25, "c")

# B) Treino (x 28-45)
ofill(28, 28, 45, H - 1)
oput(35, 27, "D")
ofill(41, 26, 42, 27); oput(41, 25, "f")
oput(39, 27, "c")

# B2) Rota alta na caverna
ofill(30, 2, 31, 7); ofill(40, 2, 43, 6); ofill(56, 2, 59, 4)
ofill(30, 23, 33, 23, "="); ofill(36, 20, 39, 20, "=")
ofill(42, 13, 48, 14)
oput(45, 12, "R"); oput(47, 12, "c"); oput(43, 12, "c")

# C) Fosso de espinhos (x 46-55) com um pilar largo no meio (vãos de 3)
ofill(46, 31, 55, H - 1)
for x in range(46, 56):
    oput(x, 30, "^")
ofill(49, 28, 52, 30)

# D) Altar da mariposa (x 56-84) com um caixão
ofill(56, 28, 84, H - 1)
ofill(62, 27, 64, 27); oput(63, 26, "m")
oput(60, 27, "c"); oput(66, 27, "c")
ofill(68, 2, 69, 21)
oput(57, 27, "C")

# E) Poço vertical (x 70-84): plataformas de 3 em 3 tiles
for (x0, x1, y) in [(71, 74, 25), (77, 80, 22), (71, 74, 19), (77, 80, 16), (79, 82, 13)]:
    ofill(x0, y, x1, y, "=")
oput(72, 18, "a")

# F) Corredor de cima (x 85-119)
ofill(85, 10, 119, H - 1)
ofill(85, 2, 99, 2)
for x in range(92, 95):
    oput(x, 9, "^")
oput(98, 9, "v")
oput(101, 9, "c")
ofill(105, 4, 108, 4, "=")
oput(106, 3, "k")
oput(111, 9, "h")
oput(115, 9, "C")

# G) Descida para o santuário (x 120-148)
ofill(120, 26, OW - 2, H - 1)
ofill(121, 14, 124, 14, "="); ofill(126, 18, 129, 18, "="); ofill(121, 22, 124, 22, "=")
oput(127, 17, "r")

# H) Santuário da foice
oput(128, 25, "D")
for x in range(131, 134):
    oput(x, 25, "^")
ofill(138, 24, 142, 25)
oput(140, 23, "S")
oput(136, 25, "c"); oput(144, 25, "c"); oput(138, 23, "c"); oput(142, 23, "c")

# regiões (nome, x0, y0, x1, y1 em tiles, ao ar livre?)
REGIONS = [
    ("Portão do Cemitério", 0, 0, 28, 33, True),
    ("Covas Rasas", 29, 0, 60, 33, True),
    ("Colina dos Corvos", 61, 0, 92, 24, True),
    ("Túnel das Raízes", 61, 25, 92, 33, True),
    ("Valas Abertas", 93, 0, 116, 33, True),
    ("Fileira dos Mausoléus", 117, 0, 142, 33, True),
    ("Capela em Ruínas", 143, 0, 176, 33, True),
    ("Portão da Cripta", 177, 0, 199, 33, True),
    ("Cripta de Entrada", X + 1, 2, X + 27, 32, False),
    ("Caverna dos Ecos", X + 28, 2, X + 55, 24, False),
    ("Campo de Treino", X + 28, 25, X + 45, 32, False),
    ("Fosso dos Espinhos", X + 46, 25, X + 55, 32, False),
    ("Altar da Mariposa", X + 56, 2, X + 69, 32, False),
    ("Poço das Vértebras", X + 70, 2, X + 84, 32, False),
    ("Corredor do Rei", X + 85, 2, X + 119, 9, False),
    ("Santuário da Foice", X + 120, 2, X + 148, 32, False),
]

here = os.path.dirname(__file__)
with open(os.path.join(here, "ossuario_regions.json"), "w", encoding="utf-8") as f:
    json.dump([{"name": n, "rect": [x0, y0, x1 - x0 + 1, y1 - y0 + 1], "outdoor": o}
               for n, x0, y0, x1, y1, o in REGIONS], f, ensure_ascii=False, indent=1)
with open(os.path.join(here, "ossuario.txt"), "w") as f:
    f.write("\n".join("".join(r) for r in g) + "\n")
with open(os.path.join(here, "ossuario_back.txt"), "w") as f:
    f.write("\n".join("".join(r) for r in back) + "\n")

try:
    from PIL import Image
    colors = {"#": (70, 64, 80), "%": (64, 92, 60), "B": (110, 110, 126), "=": (120, 86, 56),
              "^": (230, 220, 200), ".": (14, 12, 18)}
    img = Image.new("RGB", (W, H))
    for y in range(H):
        for x in range(W):
            c = colors.get(g[y][x])
            if c is None:
                c = (230, 80, 60)
            if g[y][x] == "." and back[y][x] in ",-":
                c = (40, 32, 34) if back[y][x] == "," else (44, 42, 56)
            img.putpixel((x, y), c)
    img.resize((W * 5, H * 5), Image.NEAREST).save(os.path.join(here, "ossuario_preview.png"))
except ImportError:
    pass
print("ok")
