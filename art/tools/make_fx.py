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


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    a = slash(48, 22, 6, (255, 252, 240), (238, 230, 212), (176, 162, 136), (255, 250, 235), "slash.png")
    b = slash(64, 30, 9, (255, 242, 255), (184, 112, 255), (120, 28, 72), (210, 160, 255), "slash_scythe.png", seed=3)
    c = hit_spark()
    prev = Image.new("RGBA", (b.width, 48 + 64 + 16 + 8), (24, 22, 30, 255))
    prev.paste(a, (0, 0), a); prev.paste(b, (0, 50), b); prev.paste(c, (0, 116), c)
    prev.resize((prev.width * 3, prev.height * 3), Image.NEAREST).save(
        os.path.join(os.path.dirname(__file__), "preview_fx.png"))
    print("ok")
