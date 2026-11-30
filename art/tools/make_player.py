"""Gera art/player_sheet.png: o esqueleto do Ossuário em pixel art (quadros 32x32).

Proporção "chibi" estilo Hollow Knight: crânio grande, olhos vazados com brasa,
manto curto, cachecol vermelho e perninhas de osso. Olha para a DIREITA (o jogo espelha).
Pés terminam na linha 25 (borda inferior em y=26 -> +10 do centro do quadro).

Uso:  python art/tools/make_player.py
A ordem das linhas precisa bater com ANIMS em player/player.gd
(idle, run, jump, fall, attack_side, attack_up, attack_down, dash, hurt, death, double_jump, rise,
cast, kneel, take_rib, apex, land).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from pixel import Canvas, rotate_rows  # noqa: E402
from PIL import Image  # noqa: E402

FW = FH = 32
CX = 16
STYLE = "bone"   # "bone" = fêmur | "scythe" = Foice do Ceifador (gera player_sheet_scythe.png)

HEAD = [
    "....BBBBB....",
    "..BBBBBBBdB..",
    ".BBBBBBBBBdB.",
    ".BBBBBBBBBBb.",
    "BBEEEBBBEEEBb",
    "BEEEEEBEEEEEb",
    "BEEEfEBEEEfEb",
    "BEEEeEBEEEeEb",
    "BBEEEBBBEEEbb",
    ".BBBBBBBBBBb.",
    "..bBdBdBdBb..",
    "...bbbbbbb...",
]


def head_rows(eyes="normal"):
    rows = HEAD
    if eyes == "hurt":
        rows = [r.replace("e", "W").replace("f", "W") for r in rows]
    elif eyes == "dim":
        rows = [r.replace("f", "e").replace("e", "d") for r in rows]
    elif eyes == "dark":
        rows = [r.replace("f", "E").replace("e", "E") for r in rows]
    elif eyes == "blink":
        rows = [r.replace("f", "E") for r in rows]
    elif eyes == "glow":   # magia: brasa acesa
        rows = [r.replace("f", "W").replace("e", "f") for r in rows]
    return rows


def draw_scarf(cv, x, y, length, sag, wave, phase):
    pts = []
    for i in range(1, length + 1):
        t = i / length
        px = x - i
        py = y + sag * t + wave * math.sin(phase + i * 0.9)
        pts.append((px, py))
    for i, (px, py) in enumerate(pts):
        cv.put(px, py, "R")
        if i < length * 0.6:
            cv.put(px, py + 1, "q")


def draw_weapon(cv, hx, hy, angle_deg):
    a = math.radians(angle_deg)
    ux, uy = math.cos(a), math.sin(a)
    # osso do antebraço até a mão
    for t in range(0, 10):
        cv.put(hx + ux * t, hy + uy * t, "B")
    # sombra de um lado do fêmur
    px, py = -uy, ux
    for t in range(2, 9):
        cv.put(hx + ux * t + px * 0.6, hy + uy * t + py * 0.6, "b")
    # ponta nodosa
    ex, ey = hx + ux * 10, hy + uy * 10
    for ox, oy in [(0, 0), (1, 0), (0, 1), (1, 1), (px, py), (-px, -py)]:
        cv.put(ex + ox, ey + oy, "B")
    cv.put(hx, hy, "b")


def draw_scythe(cv, hx, hy, angle_deg, length=11, flip=False):
    """Foice: cabo de madeira escura e lâmina curva de osso com fio violeta."""
    a = math.radians(angle_deg)
    ux, uy = math.cos(a), math.sin(a)
    px, py = -uy, ux
    if flip:
        px, py = -px, -py
    for t in range(-3, length + 1):
        cv.put(hx + ux * t, hy + uy * t, "w" if t % 4 == 0 else "v")
    tx, ty = hx + ux * length, hy + uy * length
    cv.put(tx, ty, "d"); cv.put(tx + ux, ty + uy, "d")
    for i in range(0, 11):
        sp = i / 10
        bx = tx + px * i * 0.95 - ux * (sp * sp * 6)
        by = ty + py * i * 0.95 - uy * (sp * sp * 6)
        cv.put(bx, by, "W" if i < 9 else "B")
        if i < 9:
            cv.put(bx - ux * 0.9, by - uy * 0.9, "p" if 2 <= i <= 6 else "B")
        if i < 5:
            cv.put(bx - ux * 1.8, by - uy * 1.8, "b")


def knight(dx=0, dy=0, head_dx=0, head_dy=0, lean=0, flare=0, cloak_h=7,
           legs=((-2, 0), (2, 0)), scarf=(6, 3, 0.6, 0.0), weapon=None,
           weapon_behind=False, eyes="normal", arm_up=False, hand=None, rib=False, chest_glow=False):
    cv = Canvas(FW, FH)
    cx = CX + dx
    neck = 15 + dy
    # cachecol (cauda atrás)
    length, sag, wave, phase = scarf
    draw_scarf(cv, cx - 4, neck, length, sag, wave, phase)
    # pernas de osso: do quadril (sob o manto) até o pé; o pé fica no chão (y 25) mesmo agachado
    if legs:
        hip_y = neck + cloak_h
        for xo, lift in legs:
            hx = cx + (1 if xo > 0 else -1)
            fx, fy = cx + xo, 25 - lift
            if hip_y < fy:
                cv.line(hx, hip_y, fx, fy - 1, "b" if xo < 0 else "B")
            cv.put(fx, fy, "B")
            cv.put(fx + 1, fy, "b")   # pé (aponta para a frente)
    # braço erguido (renascer)
    if arm_up:
        cv.line(cx + 4, neck + 3, cx + 6, neck - 9, "B")
        cv.put(cx + 5, neck - 10, "B")
        cv.put(cx + 7, neck - 10, "B")
        cv.put(cx + 6, neck - 11, "B")
    if STYLE == "scythe" and weapon is None and not arm_up:
        draw_scythe(cv, cx - 8, neck + 9, -86, length=21, flip=True)   # nas costas
    if weapon is not None and weapon_behind:
        _draw_arm_weapon(cv, cx + 3, neck + 3, weapon)
    # manto (sino)
    top = neck + 1
    for r in range(cloak_h):
        y = top + r
        f = r / max(cloak_h - 1, 1)
        hw = 3 + r * 0.65 + flare * f
        c = cx + lean * f
        x0, x1 = int(round(c - hw)), int(round(c + hw))
        for x in range(x0, x1 + 1):
            if r == cloak_h - 1 and (x - x0) % 3 == 1:
                continue  # barra rasgada
            col = "C"
            if x == x0:
                col = "k"
            elif x >= x1 - 1:
                col = "c"
            cv.put(x, y, col)
    # gola do cachecol
    for x in range(cx - 4, cx + 5):
        cv.put(x, neck, "R")
    for x in range(cx - 3, cx + 4):
        cv.put(x, neck + 1, "q")
    cv.put(cx + 4, neck + 1, "R")
    cv.put(cx + 4, neck + 2, "q")
    # brasa no peito (costela nova entrando)
    if chest_glow:
        for ox, oy, c in [(0, 0, "W"), (-1, 0, "f"), (1, 0, "f"), (0, -1, "f"), (0, 1, "f"), (-1, 1, "e"), (1, -1, "e")]:
            cv.put(cx + 1 + ox, neck + 4 + oy, c)
    # crânio
    cv.blit(head_rows(eyes), cx - 6 + head_dx, 3 + dy + head_dy)
    if weapon is not None and not weapon_behind:
        _draw_arm_weapon(cv, cx + 3, neck + 3, weapon)
    # braço livre (ajoelhar / pegar a costela)
    if hand is not None:
        hx, hy = cx + hand[0], neck + hand[1]
        cv.line(cx + 3, neck + 3, hx, hy, "B")
        cv.put(hx + 1, hy, "B")
        if rib:
            for ox, oy in [(1, -3), (2, -2), (2, -1), (2, 0), (1, 1)]:
                cv.put(hx + ox + 1, hy + oy, "W")
    cv.outline()
    return cv


def _draw_arm_weapon(cv, hx, hy, angle):
    if STYLE == "scythe":
        draw_scythe(cv, hx, hy, angle)
    else:
        draw_weapon(cv, hx, hy, angle)


def pile(eyes="normal", skull_rot=25, drop=0, spread=0):
    cv = Canvas(FW, FH)
    # ossos espalhados
    cv.line(8 - spread, 25, 12, 24, "B")
    cv.line(20, 25, 24 + spread, 24, "B")
    cv.put(13, 25, "b")
    # manto caído
    for r, hw in enumerate([5, 7, 8]):
        y = 23 + r
        for x in range(16 - hw, 16 + hw + 1):
            cv.put(x, y, "c" if x > 16 + hw - 3 else "C")
    # cachecol caído
    cv.line(9, 25, 14, 25, "R")
    cv.line(10, 24, 12, 24, "q")
    if STYLE == "scythe":
        draw_scythe(cv, 26, 25, 180, length=16)   # foice caída
    # crânio tombado
    rows = rotate_rows(head_rows(eyes), skull_rot)
    h = len(rows)
    # acha a última linha não vazia para encostar no chão
    last = max(i for i, r in enumerate(rows) if r.strip("."))
    cv.blit(rows, 16 - len(rows[0]) // 2 + 2, 24 - last + drop - 1)
    cv.outline()
    return cv


def dirt(cv, seed, amount, height):
    import random
    rnd = random.Random(seed)
    for _ in range(amount):
        x = rnd.randint(9, 23)
        y = rnd.randint(25 - height, 25)
        cv.put(x, y, rnd.choice("nnN"))


def risen(base, shift, seed, flying):
    cv = base.shifted(0, shift)
    cv.crop_below(26)
    # montinho de terra no chão
    mound = Canvas(FW, FH)
    for x in range(10, 23):
        mound.put(x, 25, "N" if x % 2 else "n")
    for x in range(12, 21):
        mound.put(x, 24, "n")
    dirt(mound, seed, flying, 8)
    mound.outline()
    mound.merge(cv)
    return mound


RUN_LEGS = [((-3, 0), (2, 1)), ((-2, 0), (1, 0)), ((-1, 1), (2, 0)),
            ((-3, 1), (2, 0)), ((-2, 0), (1, 0)), ((-1, 0), (2, 1))]

class ImgFrame:
    """Quadro já pronto como imagem (usado nos quadros girados da cambalhota)."""

    def __init__(self, img):
        self.img = img

    def image(self):
        return self.img


def spin(base, deg, trail):
    """Gira o quadro (múltiplos de 90° não perdem pixel) e desenha o rastro do giro."""
    img = base.image().rotate(-deg, resample=Image.NEAREST, center=(16, 14))
    out = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    if trail:
        # arco de vento atrás do giro (sentido horário = cambalhota para a frente)
        for k in range(28):
            t = k / 27
            a = math.radians(deg - 150 + t * 120 - 90)
            for r, alpha in ((13.5, 150), (12.5, 90)):
                x, y = int(round(16 + math.cos(a) * r)), int(round(14 + math.sin(a) * r))
                if 0 <= x < FW and 0 <= y < FH:
                    out.putpixel((x, y), (238, 230, 212, int(alpha * (0.25 + 0.75 * t))))
    out.alpha_composite(img)
    return ImgFrame(out)


def streaks(cv, strength):
    """Linhas de velocidade atrás do corpo (dash)."""
    img = cv.image()
    out = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    for y, length, a in [(9, 7, 0.45), (13, 11, 0.7), (17, 9, 0.55)]:   # só no tronco: pernas à mostra
        for k in range(length):
            x = 9 - k
            if 0 <= x < FW:
                alpha = int(255 * a * strength * (1 - k / length))
                out.putpixel((x, y), (232, 224, 204, alpha))
    out.alpha_composite(img)
    return ImgFrame(out)


def run_cycle(n=8):
    """Passada com peso: contato -> amortece (corpo desce) -> passagem -> impulso (sobe).
    O crânio chega atrasado um quadro (balança com o passo)."""
    bobs = [0, 1, 0, -1, 0, 1, 0, -1]
    frames = []
    for i in range(n):
        th = i / n * 2 * math.pi
        fx = round(3.4 * math.cos(th))          # perna A: frente/trás
        bx = round(3.4 * math.cos(th + math.pi))
        la = 2 if math.sin(th) > 0.6 else (1 if math.sin(th) > 0.1 else 0)
        lb = 2 if math.sin(th + math.pi) > 0.6 else (1 if math.sin(th + math.pi) > 0.1 else 0)
        dy = bobs[i]
        head_lag = bobs[i - 1] - dy               # crânio atrasado
        frames.append(knight(dy=dy, head_dy=head_lag, lean=-2, cloak_h=6,
                             flare=0.5 + 0.6 * (1 if dy > 0 else 0),
                             legs=((fx, la), (bx, lb)), scarf=(7, -dy, 1.0, i * 0.8)))
    return frames


def build_anims():
    ANIMS = [
        # respiração lenta: o crânio desce 1 px no meio e o manto abre um pouquinho
        ("idle", [knight(head_dy=hd, flare=fl, scarf=(6, 3, 0.6, ph))
                  for hd, fl, ph in [(0, 0.0, 0.0), (0, 0.3, 0.7), (1, 0.6, 1.4), (1, 0.6, 2.1),
                                     (1, 0.3, 2.8), (0, 0.0, 3.5)]]),
        ("run", run_cycle(8)),
        ("jump", [knight(legs=((-2, 0), (2, 0)), flare=-1, scarf=(6, 5, 0.4, 0.0)),
                  knight(legs=((-2, 1), (2, 1)), cloak_h=6, scarf=(6, 4, 0.5, 0.8)),
                  knight(legs=((-1, 1), (1, 1)), cloak_h=6, scarf=(6, 3, 0.5, 1.6))]),
        ("fall", [knight(flare=f, legs=((-3, 0), (3, 0)), scarf=(6, sg, 0.6, ph))
                  for f, sg, ph in [(2, -3, 0.0), (2.6, -4, 1.0), (2.2, -4, 2.0)]]),
        ("attack_side", [knight(dx=-1, lean=1, weapon=-135, weapon_behind=True, scarf=(6, 2, 0.5, 0.0)),
                         knight(dx=1, lean=-2, weapon=-25, scarf=(7, 0, 0.6, 0.8)),
                         knight(dx=1, lean=-2, weapon=15, scarf=(7, 0, 0.6, 1.6)),
                         knight(dx=0, lean=-1, weapon=60, scarf=(6, 2, 0.6, 2.4))]),
        ("attack_up", [knight(head_dy=1, weapon=175, weapon_behind=True, scarf=(6, 3, 0.5, 0.0)),
                       knight(head_dy=1, weapon=-130, scarf=(6, 3, 0.5, 0.8)),
                       knight(head_dy=1, weapon=-75, scarf=(6, 3, 0.5, 1.6)),
                       knight(weapon=-40, scarf=(6, 3, 0.5, 2.4))]),
        ("attack_down", [knight(legs=((-2, 1), (2, 1)), weapon=-100, weapon_behind=True, scarf=(6, -2, 0.5, 0.0)),
                         knight(legs=((-2, 1), (2, 1)), weapon=40, scarf=(6, -2, 0.5, 0.8)),
                         knight(legs=((-2, 1), (2, 1)), weapon=88, scarf=(6, -3, 0.5, 1.6)),
                         knight(legs=((-2, 1), (2, 1)), weapon=110, scarf=(6, -3, 0.5, 2.4))]),
        # dash: antecipa, explode, desliza e freia
        ("dash", [knight(dx=-1, dy=1, head_dy=1, lean=1, cloak_h=6, legs=((-2, 0), (2, 0)), scarf=(6, 2, 0.5, 0.0)),
                  streaks(knight(dx=2, dy=1, lean=-6, cloak_h=5, flare=-1, legs=((-6, 2), (4, 0)), scarf=(11, -1, 0.3, 0.0)), 1.0),
                  streaks(knight(dx=2, dy=0, lean=-5, cloak_h=5, flare=-1, legs=((5, 2), (-4, 0)), scarf=(11, -1, 0.6, 1.2)), 0.7),
                  streaks(knight(dx=2, dy=1, lean=-5, cloak_h=5, flare=-1, legs=((-6, 1), (4, 0)), scarf=(10, 0, 0.6, 2.2)), 0.35),
                  knight(dx=0, dy=1, head_dy=1, lean=2, cloak_h=6, flare=2, legs=((5, 0), (-2, 0)), scarf=(8, -2, 0.8, 3.0))]),
        ("hurt", [knight(dx=-1, lean=2, eyes="hurt", legs=((-3, 0), (3, 0)), scarf=(6, -2, 1.0, 0.0)),
                  knight(dx=-1, lean=2, head_dy=1, eyes="hurt", legs=((-3, 0), (3, 0)), scarf=(6, -2, 1.0, 1.0))]),
        ("death", [knight(dy=1, eyes="hurt", legs=((-3, 0), (3, 0)), scarf=(6, -2, 1.0, 0.0)),
                   knight(dy=3, head_dy=1, cloak_h=5, flare=2, legs=None, scarf=(6, 1, 0.5, 0.0)),
                   pile(skull_rot=10, drop=-3),
                   pile(skull_rot=25),
                   pile(skull_rot=25, eyes="dim"),
                   pile(skull_rot=25, eyes="dark")]),
    ]

    # pulo duplo: recolhe os joelhos e CHUTA o ar para baixo (sem cambalhota);
    # o manto e o cachecol abrem para cima com o impulso
    ANIMS.append(("double_jump", [
        knight(dy=-1, head_dy=1, cloak_h=5, flare=-1, legs=((-2, 4), (2, 4)), scarf=(6, 3, 0.4, 0.0)),
        knight(dy=-2, cloak_h=6, flare=-1, legs=((-1, 5), (2, 5)), scarf=(6, 4, 0.4, 0.6)),
        knight(dy=-3, head_dy=-1, cloak_h=7, flare=4, legs=((-1, 0), (1, 0)), eyes="glow", scarf=(9, 6, 1.0, 1.2)),
        knight(dy=-3, head_dy=-1, cloak_h=7, flare=3, legs=((-2, 0), (2, 1)), eyes="glow", scarf=(9, 5, 1.0, 1.8)),
        knight(dy=-2, cloak_h=7, flare=2, legs=((-2, 1), (2, 2)), scarf=(8, 3, 0.8, 2.4)),
        knight(dy=-1, flare=1, legs=((-2, 1), (2, 1)), scarf=(7, 2, 0.6, 3.0)),
    ]))

    _rise_base = knight(arm_up=True)
    _idle = knight()
    ANIMS.append(("rise", [
        risen(_rise_base, 40, 1, 2),
        risen(_rise_base, 19, 2, 5),
        risen(_rise_base, 14, 3, 7),
        risen(_rise_base, 10, 4, 8),
        risen(knight(), 6, 5, 6),
        risen(knight(), 3, 6, 4),
        risen(knight(flare=1, dy=1, legs=((-3, 0), (3, 0))), 0, 7, 3),
        risen(_idle, 0, 8, 1),
    ]))

    # conjurar magia (linha 14): recua, solta, acompanha, volta
    ANIMS.append(("cast", [
        knight(dx=-1, lean=2, head_dy=1, weapon=-150, weapon_behind=True, eyes="glow", scarf=(6, 3, 0.6, 0.0)),
        knight(dx=2, lean=-4, flare=3, weapon=0, eyes="glow", scarf=(9, -1, 0.8, 1.0)),
        knight(dx=2, lean=-3, flare=2, weapon=18, eyes="glow", scarf=(8, 0, 0.8, 2.0)),
        knight(dx=0, lean=-1, flare=1, weapon=55, scarf=(6, 2, 0.6, 3.0)),
    ]))
    # ajoelhar ao lado da ossada (linha 15)
    ANIMS.append(("kneel", [
        knight(dy=1, head_dy=1, cloak_h=6, lean=1, scarf=(6, 4, 0.4, 0.0)),
        knight(dy=3, head_dy=1, cloak_h=5, flare=3, legs=None, scarf=(6, 2, 0.4, 0.6)),
        knight(dy=4, head_dy=1, cloak_h=4, flare=3, legs=None, hand=(7, 8), scarf=(6, 1, 0.4, 1.2)),
    ]))
    # puxa a costela, levanta e encaixa no peito (linha 16)
    ANIMS.append(("take_rib", [
        knight(dy=4, head_dy=1, cloak_h=4, flare=3, legs=None, hand=(6, 5), rib=True, scarf=(6, 1, 0.4, 1.8)),
        knight(dy=2, head_dy=0, cloak_h=6, flare=1, hand=(4, 1), rib=True, scarf=(6, 2, 0.5, 2.4)),
        knight(dy=0, flare=2, chest_glow=True, eyes="glow", scarf=(7, 1, 0.8, 3.0)),
        knight(dy=0, flare=1, chest_glow=True, scarf=(6, 3, 0.6, 3.6)),
    ]))

    # ápice do pulo (flutua um instante) e aterrissagem (amortece)
    ANIMS.append(("apex", [knight(flare=1, legs=((-2, 1), (2, 1)), scarf=(7, 0, 0.6, 0.5)),
                           knight(flare=1.6, legs=((-2, 0), (2, 1)), scarf=(7, -1, 0.6, 1.5))]))
    ANIMS.append(("land", [knight(dy=1, head_dy=1, cloak_h=6, flare=3, legs=((-3, 0), (3, 0)), scarf=(6, 4, 0.4, 0.0)),
                           knight(flare=1, legs=((-2, 0), (2, 0)), scarf=(6, 3, 0.5, 0.8))]))


    return ANIMS


def render(style, filename, preview):
    global STYLE
    STYLE = style
    anims = build_anims()
    cols = max(len(f) for _, f in anims)
    sheet = Image.new("RGBA", (cols * FW, len(anims) * FH), (0, 0, 0, 0))
    for row, (name, frames) in enumerate(anims):
        for i, cv in enumerate(frames):
            sheet.paste(cv.image(), (i * FW, row * FH))
        print(f"{style} linha {row}: {name} ({len(frames)} quadros)")
    root = os.path.join(os.path.dirname(__file__), "..")
    sheet.save(os.path.join(root, filename))
    # prévia ampliada só para conferência (fica fora do Godot)
    sheet.resize((sheet.width * 4, sheet.height * 4), Image.NEAREST).save(
        os.path.join(os.path.dirname(__file__), preview))
    STYLE = "bone"


def main():
    render("bone", "player_sheet.png", "preview_player.png")
    render("scythe", "player_sheet_scythe.png", "preview_player_scythe.png")


if __name__ == "__main__":
    main()
