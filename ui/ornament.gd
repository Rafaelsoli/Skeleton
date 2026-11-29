class_name Ornament
## Desenho vetorial de ornamentos em traço fino (estilo dos menus do Hollow Knight).
## Tudo é chamado dentro de _draw() de algum CanvasItem.

const BONE := Color("e8e0cc")
const DIM := Color("8a8494")
const GOLD := Color("ecc060")
const RED := Color("d0675f")
const LINE := 0.6


static func diamond(ci: CanvasItem, c: Vector2, r: float, color: Color, filled := false, width := LINE) -> void:
	var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0), c + Vector2(0, -r)])
	if filled:
		ci.draw_colored_polygon(pts.slice(0, 4), color)
	ci.draw_polyline(pts, color, width, true)


## Caracol: espiral que fecha para dentro. dir = 1 abre para a direita, -1 para a esquerda.
static func curl(ci: CanvasItem, origin: Vector2, r0: float, dir: float, up: float, color: Color, turns := 1.1, width := LINE) -> void:
	var pts := PackedVector2Array()
	var steps := 32
	for i in steps + 1:
		var t := float(i) / steps
		var a := t * turns * TAU
		var r := r0 * (1.0 - t * 0.8)
		pts.append(origin + Vector2(-sin(a) * dir, (cos(a) - 1.0) * up) * r)
	ci.draw_polyline(pts, color, width, true)


## Linha divisória com losango no meio e caracóis nas pontas.
static func divider(ci: CanvasItem, center: Vector2, half: float, color: Color, width := LINE) -> void:
	ci.draw_line(center + Vector2(-half, 0), center + Vector2(-5, 0), color, width, true)
	ci.draw_line(center + Vector2(5, 0), center + Vector2(half, 0), color, width, true)
	diamond(ci, center, 2.6, color, true)
	diamond(ci, center + Vector2(-half, 0), 1.2, color, true)
	diamond(ci, center + Vector2(half, 0), 1.2, color, true)


## Faixa de cabeçalho/rodapé: linha longa, losangos e um par de caracóis espelhados no centro.
static func band(ci: CanvasItem, y: float, x0: float, x1: float, color: Color, up := 1.0) -> void:
	var cx := (x0 + x1) / 2.0
	ci.draw_line(Vector2(x0, y), Vector2(cx - 34, y), color, LINE, true)
	ci.draw_line(Vector2(cx + 34, y), Vector2(x1, y), color, LINE, true)
	ci.draw_line(Vector2(x0 + 6, y + 2.5 * up), Vector2(cx - 40, y + 2.5 * up), Color(color, 0.35), 0.4, true)
	ci.draw_line(Vector2(cx + 40, y + 2.5 * up), Vector2(x1 - 6, y + 2.5 * up), Color(color, 0.35), 0.4, true)
	for side in [-1.0, 1.0]:
		curl(ci, Vector2(cx + side * 34, y), 9.0, -side, up, color)
		curl(ci, Vector2(cx + side * 20, y), 5.0, side, -up, Color(color, 0.7))
		diamond(ci, Vector2(x0 if side < 0 else x1, y), 2.0, color, true)
	diamond(ci, Vector2(cx, y), 4.0, color)
	diamond(ci, Vector2(cx, y), 1.8, color, true)


## Cantoneira: dois traços em L com um caracol.
static func corner(ci: CanvasItem, p: Vector2, sx: float, sy: float, color: Color) -> void:
	ci.draw_line(p, p + Vector2(18 * sx, 0), color, LINE, true)
	ci.draw_line(p, p + Vector2(0, 18 * sy), color, LINE, true)
	curl(ci, p + Vector2(18 * sx, 0), 4.0, -sx, -sy, Color(color, 0.8))
	curl(ci, p + Vector2(0, 18 * sy), 4.0, sx, sy, Color(color, 0.8), 0.9)
	diamond(ci, p, 1.6, color, true)


## Moldura redonda ornamentada (retrato).
static func ring(ci: CanvasItem, c: Vector2, r: float, color: Color) -> void:
	ci.draw_arc(c, r, 0, TAU, 96, color, LINE, true)
	ci.draw_arc(c, r - 3, 0, TAU, 96, Color(color, 0.35), 0.4, true)
	for k in 4:
		var d := Vector2.from_angle(k * PI / 2.0 - PI / 2.0)
		diamond(ci, c + d * r, 2.4, color, true)
	for k in 4:
		var d := Vector2.from_angle(k * PI / 2.0 - PI / 4.0)
		ci.draw_line(c + d * (r + 2), c + d * (r + 6), Color(color, 0.6), 0.5, true)
