"""Utilitários de pixel art usados pelos geradores (make_player.py, make_world.py, make_hud.py)."""
import math
from PIL import Image

PAL = {
    "o": (22, 17, 24, 255),     # contorno
    "B": (238, 230, 212, 255),  # osso claro
    "b": (190, 176, 150, 255),  # osso sombra
    "d": (122, 108, 92, 255),   # osso escuro / rachadura
    "E": (12, 9, 14, 255),      # órbita
    "e": (232, 72, 48, 255),    # brasa
    "f": (255, 170, 110, 255),  # brilho da brasa
    "C": (56, 49, 64, 255),     # manto
    "c": (36, 31, 43, 255),     # manto sombra
    "k": (82, 73, 92, 255),     # manto luz
    "R": (160, 34, 38, 255),    # cachecol
    "q": (100, 20, 28, 255),    # cachecol sombra
    "W": (255, 250, 240, 255),  # branco
    "n": (96, 74, 56, 255),     # terra
    "N": (64, 48, 38, 255),     # terra escura
    "s": (112, 110, 120, 255),  # pedra
    "S": (78, 76, 88, 255),     # pedra sombra
    "t": (146, 144, 152, 255),  # pedra luz
    "w": (104, 74, 50, 255),    # madeira
    "v": (70, 49, 34, 255),     # madeira sombra
    "y": (186, 150, 92, 255),   # palha
    "Y": (140, 108, 62, 255),   # palha sombra
    "g": (36, 33, 40, 255),     # cinza escuro (vazio)
    "G": (58, 54, 64, 255),     # cinza médio
    "p": (176, 104, 255, 255),  # violeta (foice lendária)
    "P": (98, 50, 168, 255),    # violeta escuro
    "Q": (236, 192, 96, 255),   # ouro
    "U": (164, 120, 52, 255),   # ouro escuro
    "h": (14, 11, 18, 235),     # fundo das molduras (quase opaco)
    "H": (26, 22, 32, 240),     # fundo das molduras (borda interna)
}


class Canvas:
    """Grade de pixels com chaves da paleta. Desenha sem contorno e o contorno é aplicado no fim."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = {}

    def put(self, x, y, c):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < self.w and 0 <= y < self.h and c and c != ".":
            self.px[(x, y)] = c

    def get(self, x, y):
        return self.px.get((x, y))

    def erase(self, x, y):
        self.px.pop((int(x), int(y)), None)

    def blit(self, rows, x0, y0, flip=False):
        for j, row in enumerate(rows):
            if flip:
                row = row[::-1]
            for i, ch in enumerate(row):
                if ch != ".":
                    self.put(x0 + i, y0 + j, ch)

    def line(self, x0, y0, x1, y1, c, thick=1):
        x0, y0, x1, y1 = int(round(x0)), int(round(y0)), int(round(x1)), int(round(y1))
        dx, dy = abs(x1 - x0), -abs(y1 - y0)
        sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
        err = dx + dy
        while True:
            self.put(x0, y0, c)
            if thick > 1:
                self.put(x0 + 1, y0, c)
                self.put(x0, y0 + 1, c)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 >= dy:
                err += dy
                x0 += sx
            if e2 <= dx:
                err += dx
                y0 += sy

    def rect(self, x0, y0, x1, y1, c):
        for y in range(int(y0), int(y1) + 1):
            for x in range(int(x0), int(x1) + 1):
                self.put(x, y, c)

    def ellipse(self, cx, cy, rx, ry, c):
        for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
            for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
                if ((x - cx) / max(rx, 0.01)) ** 2 + ((y - cy) / max(ry, 0.01)) ** 2 <= 1.0:
                    self.put(x, y, c)

    def outline(self, color="o", diagonal=False):
        add = []
        nb = [(1, 0), (-1, 0), (0, 1), (0, -1)]
        if diagonal:
            nb += [(1, 1), (-1, 1), (1, -1), (-1, -1)]
        for (x, y) in list(self.px):
            for dx, dy in nb:
                p = (x + dx, y + dy)
                if p not in self.px and 0 <= p[0] < self.w and 0 <= p[1] < self.h:
                    add.append(p)
        for p in add:
            self.px[p] = color

    def crop_below(self, y_limit):
        for p in [p for p in self.px if p[1] >= y_limit]:
            del self.px[p]

    def shifted(self, dx, dy):
        c = Canvas(self.w, self.h)
        for (x, y), v in self.px.items():
            c.put(x + dx, y + dy, v)
        return c

    def merge(self, other):
        for p, v in other.px.items():
            self.px[p] = v

    def image(self):
        img = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        for (x, y), v in self.px.items():
            img.putpixel((x, y), PAL[v])
        return img


def rotate_rows(rows, deg):
    """Gira um desenho ascii (vizinho mais próximo). Usado na pilha de ossos da morte."""
    h, w = len(rows), max(len(r) for r in rows)
    cx, cy = (w - 1) / 2, (h - 1) / 2
    a = math.radians(deg)
    size = int(math.ceil(math.hypot(w, h))) + 1
    out = [["."] * size for _ in range(size)]
    ox, oy = (size - 1) / 2, (size - 1) / 2
    for y in range(size):
        for x in range(size):
            rx = (x - ox) * math.cos(a) + (y - oy) * math.sin(a) + cx
            ry = -(x - ox) * math.sin(a) + (y - oy) * math.cos(a) + cy
            ix, iy = int(round(rx)), int(round(ry))
            if 0 <= iy < h and 0 <= ix < len(rows[iy]):
                out[y][x] = rows[iy][ix]
    return ["".join(r) for r in out]
