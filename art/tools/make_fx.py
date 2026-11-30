"""Efeitos de golpe em art/fx/: slash.png (fêmur), slash_scythe.png (foice) e hit_spark.png.

O arco de cada quadro é desenhado em volta de um centro em (largura/6, altura/2),
apontando para a DIREITA e varrendo de cima para baixo. O player rotaciona.
Uso:  python art/tools/make_fx.py
"""
import math
import os
import random
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "fx")

# (cabeça do arco, cauda do arco, opacidade) em graus; negativo = para cima
FRAMES = [(-20, -64, 1.0), (30, -64, 1.0), (64, -24, 0.85), (64, 22, 0.45)]


def q(a):
    """Opacidade em degraus (visual de pixel art)."""
    return max(0, min(255, int(round(a * 4)) * 64 - 1)) if a > 0.05 else 0


def slash(size, radius, thick, edge, mid, inner, glow, name, seed=1):
    rnd = random.Random(seed)
    cx, cy = size / 6.0, size / 2.0
    sheet = Image.new("RGBA", (size * len(FRAMES), size), (0, 0, 0, 0))
    for f, (head, tail, amult) in enumerate(FRAMES):
        img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        span = head - tail
        for y in range(size):
            for x in range(size):
                dx, dy = x + 0.5 - cx, y + 0.5 - cy
                r = math.hypot(dx, dy)
                ang = math.degrees(math.atan2(dy, dx))
                if not (tail <= ang <= head):
                    continue
                s = (ang - tail) / span            # 0 na cauda, 1 na cabeça
                th = 1.0 + (thick - 1.0) * (s ** 0.8)
                if head - ang < 8:                 # ponta arredondada
                    th *= 0.45 + 0.55 * (head - ang) / 8
                depth = radius - r
                if depth < -1.0 or depth >= th:
                    continue
                if depth < 0:                       # brilho fora do fio
                    col, a = glow, 0.35 * s
                else:
                    d = depth / th
                    col = edge if d < 0.2 else (mid if d < 0.6 else inner)
                    a = (0.3 + 0.7 * s) * (1.0 - 0.45 * d)
                a *= amult
                if a > 0.05:
                    img.putpixel((x, y), col + (q(a),))
        # faíscas soltas perto da cabeça nos últimos quadros
        if f >= 1:
            for _ in range(4 + f * 2):
                ang = math.radians(head - rnd.uniform(0, 30))
                rr = radius + rnd.uniform(1, 6 + f * 2)
                px, py = int(cx + math.cos(ang) * rr), int(cy + math.sin(ang) * rr)
                if 0 <= px < size and 0 <= py < size:
                    img.putpixel((px, py), edge + (q(0.9 * amult),))
        sheet.paste(img, (f * size, 0))
    sheet.save(os.path.join(OUT, name))
    return sheet


def hit_spark():
    size = 16
    sheet = Image.new("RGBA", (size * 4, size), (0, 0, 0, 0))
    W, B = (255, 252, 240), (238, 230, 212)
    for f, (ln, gap, diag) in enumerate([(2, 0, 1), (5, 0, 3), (7, 2, 4), (7, 5, 0)]):
        img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        c = 7.5
        for i in range(gap, ln + 1):
            for sx, sy in [(1, 0), (-1, 0), (0, 1), (0, -1)]:
                x, y = int(c + sx * i + 0.5), int(c + sy * i + 0.5)
                if 0 <= x < size and 0 <= y < size:
                    img.putpixel((x, y), (W if i < ln - 1 else B) + (255 if f < 3 else 140,))
        for i in range(max(gap - 1, 1), diag + 1):
            for sx, sy in [(1, 1), (-1, 1), (1, -1), (-1, -1)]:
                x, y = int(c + sx * i + 0.5), int(c + sy * i + 0.5)
                img.putpixel((x, y), B + (200,))
        if f == 0:
            for x in range(6, 10):
                for y in range(6, 10):
                    img.putpixel((x, y), W + (255,))
        sheet.paste(img, (f * size, 0))
    sheet.save(os.path.join(OUT, "hit_spark.png"))
    return sheet


def spell_fx():
    """Efeitos das magias: osso girando, corte espectral, tremor e brasa."""
    # osso arremessado (12x12, 4 ângulos)
    sheet = Image.new("RGBA", (12 * 4, 12), (0, 0, 0, 0))
    for f, ang in enumerate([0, 45, 90, 135]):
        img = Image.new("RGBA", (12, 12), (0, 0, 0, 0))
        a = math.radians(ang)
        for t_ in range(-4, 5):
            x, y = int(round(5.5 + math.cos(a) * t_)), int(round(5.5 + math.sin(a) * t_))
            img.putpixel((x, y), (238, 230, 212, 255))
        for end in (-5, 5):
            x, y = int(round(5.5 + math.cos(a) * end)), int(round(5.5 + math.sin(a) * end))
            for ox, oy in [(0, 0), (1, 0), (0, 1), (-1, 0), (0, -1)]:
                if 0 <= x + ox < 12 and 0 <= y + oy < 12:
                    img.putpixel((x + ox, y + oy), (238, 230, 212, 255) if (ox, oy) == (0, 0) else (190, 176, 150, 255))
        sheet.paste(img, (f * 12, 0))
    sheet.save(os.path.join(OUT, "spell_bone.png"))

    # corte espectral (48x48, 4 quadros tremulando) — meia-lua fantasma violeta
    size, R, thick = 48, 18, 8
    cx, cy = 14.0, 24.0
    sheet = Image.new("RGBA", (size * 4, size), (0, 0, 0, 0))
    for f in range(4):
        img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        wob = [0, 1, 0, -1][f]
        for y in range(size):
            for x in range(size):
                dx, dy = x + 0.5 - cx, y + 0.5 - cy
                r = math.hypot(dx, dy)
                ang = math.degrees(math.atan2(dy, dx))
                if abs(ang) > 70:
                    continue
                s_ = 1 - abs(ang) / 70
                th = 1.5 + (thick - 1.5) * s_
                depth = R + wob - r
                if depth < -1.5 or depth >= th:
                    continue
                if depth < 0:
                    col, a = (210, 160, 255), 0.35 * s_
                else:
                    d = depth / th
                    col = (255, 240, 255) if d < 0.18 else ((186, 120, 255) if d < 0.55 else (110, 40, 160))
                    a = (0.35 + 0.65 * s_) * (1 - 0.5 * d)
                img.putpixel((x, y), col + (q(a * (0.85 + 0.15 * (f % 2))),))
        # rastro de fumaça atrás
        rnd = random.Random(f)
        for _ in range(14):
            x = rnd.randint(0, 12); y = rnd.randint(12, 36)
            img.putpixel((x, y), (150, 90, 220, q(rnd.uniform(0.2, 0.5))))
        sheet.paste(img, (f * size, 0))
    sheet.save(os.path.join(OUT, "spell_spectral.png"))

    # tremor (32x32, 4 quadros): espinhos de osso brotando do chão + poeira
    sheet = Image.new("RGBA", (32 * 4, 32), (0, 0, 0, 0))
    for f, h in enumerate([5, 12, 16, 9]):
        img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
        for i, sx in enumerate([6, 13, 19, 25]):
            hh = max(2, h - (i % 2) * 4)
            for y in range(32 - hh, 32):
                w = (y - (32 - hh)) * 0.25
                for x in range(int(sx - w), int(sx + w) + 1):
                    if 0 <= x < 32:
                        img.putpixel((x, y), (238, 230, 212, 255) if x <= sx else (190, 176, 150, 255))
        rnd = random.Random(f + 9)
        for _ in range(10 + f * 4):
            x = rnd.randint(0, 31); y = rnd.randint(32 - h - 6, 31)
            img.putpixel((x, y), (146, 140, 150, q(0.6)))
        sheet.paste(img, (f * 32, 0))
    sheet.save(os.path.join(OUT, "spell_quake.png"))

    # brasa (partícula 3x3)
    img = Image.new("RGBA", (3, 3), (0, 0, 0, 0))
    for (x, y), c in {(1, 1): (255, 230, 180, 255), (0, 1): (232, 72, 48, 200), (2, 1): (232, 72, 48, 200), (1, 0): (232, 72, 48, 200), (1, 2): (232, 72, 48, 200)}.items():
        img.putpixel((x, y), c)
    img.save(os.path.join(OUT, "ember.png"))


def double_jump_fx():
    """Pulo duplo: asas de costela que batem PARA BAIXO (empurram o ar) + anel de impulso.
    double_jump_wings.png: 6 quadros 56x32 (ombro em (28,14)); double_jump_ring.png: 6 quadros 48x12."""
    import sys
    sys.path.insert(0, os.path.dirname(__file__))
    from pixel import Canvas
    # (ângulo da costela de cima, abertura entre costelas, tamanho, cor, falhas)
    frames = [(110, 20, 0.55, "B", 0), (80, 22, 1.0, "B", 0), (40, 22, 1.05, "B", 0),
              (10, 20, 1.0, "B", 0), (2, 18, 0.95, "b", 2), (-4, 16, 0.85, "b", 3)]
    wings = Image.new("RGBA", (56 * 6, 32), (0, 0, 0, 0))
    for f, (top, gap, grow, col, holes) in enumerate(frames):
        cv = Canvas(56, 32)
        for side in (-1, 1):
            for k, ln in enumerate([18, 16, 13, 10]):
                a = math.radians(top - k * gap)
                L = ln * grow
                x0, y0 = 28 + side * 3, 14
                pts = []
                for i in range(int(L) + 1):
                    t = i / max(L, 1)
                    bend = math.sin(t * math.pi) * 2.0      # costela curvada
                    x = x0 + side * (math.cos(a) * i + math.sin(a) * bend)
                    y = y0 - math.sin(a) * i + math.cos(a) * bend
                    pts.append((x, y))
                for i, (x, y) in enumerate(pts):
                    if holes and (i + k) % holes == 0:
                        continue
                    cv.put(x, y, col)
                ex, ey = pts[-1]
                if not holes:
                    cv.put(ex + side, ey, col)
                    if 1 <= f <= 3:
                        cv.put(ex, ey - 1, "e")   # ponta de brasa (vira a cor dos olhos)
        if f <= 3:
            cv.outline()
        wings.paste(cv.image(), (f * 56, 0))
    wings.save(os.path.join(OUT, "double_jump_wings.png"))

    ring = Image.new("RGBA", (48 * 6, 12), (0, 0, 0, 0))
    for f in range(6):
        rx, ry = 5 + f * 3.6, 1.6 + f * 0.7
        alpha = [255, 255, 220, 160, 100, 50][f]
        for k in range(160):
            a = k / 160 * math.tau
            x = int(round(24 + math.cos(a) * rx))
            y = int(round(6 + math.sin(a) * ry))
            if 0 <= x < 48 and 0 <= y < 12:
                front = math.sin(a) > 0
                ring.putpixel((f * 48 + x, y), (255, 248, 236, alpha if front else alpha // 2))
    ring.save(os.path.join(OUT, "double_jump_ring.png"))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    spell_fx()
    double_jump_fx()
    a = slash(48, 22, 6, (255, 252, 240), (238, 230, 212), (176, 162, 136), (255, 250, 235), "slash.png")
    b = slash(64, 30, 9, (255, 242, 255), (184, 112, 255), (120, 28, 72), (210, 160, 255), "slash_scythe.png", seed=3)
    c = hit_spark()
    prev = Image.new("RGBA", (b.width, 48 + 64 + 16 + 8), (24, 22, 30, 255))
    prev.paste(a, (0, 0), a); prev.paste(b, (0, 50), b); prev.paste(c, (0, 116), c)
    prev.resize((prev.width * 3, prev.height * 3), Image.NEAREST).save(
        os.path.join(os.path.dirname(__file__), "preview_fx.png"))
    print("ok")
