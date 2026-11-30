class_name MapPage
extends Control
## Página MAPA (tecla M). Mostra só o que você já explorou: salas preenchidas,
## paredes em traço fino, nomes das regiões e marcadores:
##   você (pulsando, na cor dos olhos) · túmulo (cruz) · sua cruz da morte (X vermelho) · ossos não pegos (losango)

const AREA := Rect2(30, 58, 420, 164)
const FILL := Color(0.15, 0.14, 0.19, 0.95)
const WALL := Color(0.86, 0.82, 0.74, 0.9)
const SCALE := 4.0   ## pixels (da resolução base) por tile

var _t := 0.0
var _view: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view = Control.new()
	_view.position = AREA.position
	_view.size = AREA.size
	_view.clip_contents = true
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw_map)
	var frame := NinePatchRect.new()   # placa de pedra em volta do mapa
	frame.texture = preload("res://art/menu/plaque.png")
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for side in ["left", "top", "right", "bottom"]:
		frame.set("patch_margin_" + side, 6)
	frame.position = AREA.position - Vector2(8, 8)
	frame.size = AREA.size + Vector2(16, 16)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	add_child(_view)


func refresh() -> void:
	queue_redraw()
	_view.queue_redraw()


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_t += delta
		_view.queue_redraw()


func _level() -> Node:
	var scene := get_tree().current_scene
	return scene if scene and scene.has_method("map_info") and scene.map_info() != null else null


func _draw() -> void:
	var level := _level()
	var here: String = Game.current_region
	_left_text(here if here != "" else "Ossuário", Vector2(AREA.position.x - 4, AREA.position.y - 16), 10, Ornament.BONE, UIFonts.title(1), self)
	var lx := AREA.position.x + 6.0
	var ly := AREA.end.y + 19.0
	_cross_icon(self, Vector2(lx, ly))
	_left_text("túmulo", Vector2(lx + 8, ly + 3), 9, Ornament.DIM, UIFonts.body(), self)
	_death_icon(self, Vector2(lx + 58, ly))
	_left_text("sua cruz", Vector2(lx + 66, ly + 3), 9, Ornament.DIM, UIFonts.body(), self)
	Ornament.diamond(self, Vector2(lx + 120, ly), 1.8, Ornament.BONE, true)
	_left_text("osso", Vector2(lx + 127, ly + 3), 9, Ornament.DIM, UIFonts.body(), self)
	draw_circle(Vector2(lx + 164, ly), 2.2, Ornament.BONE)
	_left_text("você", Vector2(lx + 171, ly + 3), 9, Ornament.DIM, UIFonts.body(), self)
	if level == null:
		_text("Nada mapeado aqui.", AREA.get_center(), 10, Ornament.DIM, UIFonts.italic(), self)


func _left_text(txt: String, pos: Vector2, size: int, color: Color, font: Font, ci: CanvasItem) -> void:
	ci.draw_string(font, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


# O mapa em si é desenhado num filho que recorta (o mapa pode ser maior que a área e rola até você)
func _draw_map() -> void:
	var level := _level()
	if level == null:
		return
	var ci := _view
	var info: Dictionary = level.map_info()
	var rect: Rect2i = info.rect
	var w := rect.size.x
	var h := rect.size.y
	var size_px := _view.size
	var s := minf(SCALE, size_px.y / h)
	var map_px := Vector2(w, h) * s
	var origin := (size_px - map_px) / 2.0
	if map_px.x > size_px.x and Game.has_player():
		var pc: float = (Game.player.global_position.x / float(info.tile) - rect.position.x) * s
		origin.x = clampf(size_px.x / 2.0 - pc, size_px.x - map_px.x, 0.0)
	origin = origin.round()
	var cells: PackedByteArray = info.cells          # 0 vazio, 1 pedra, 2 plataforma
	var seen: PackedByteArray = Game.explored_for(level)

	for y in h:
		var run := -1
		for x in w + 1:
			var open := x < w and cells[y * w + x] != 1 and seen[y * w + x] == 1
			if open and run < 0:
				run = x
			elif not open and run >= 0:
				ci.draw_rect(Rect2(origin + Vector2(run, y) * s, Vector2(x - run, 1) * s), FILL)
				run = -1
	for y in h:
		for x in w:
			var i := y * w + x
			if cells[i] == 1 or seen[i] == 0:
				continue
			var p := origin + Vector2(x, y) * s
			if y == 0 or cells[i - w] == 1:
				ci.draw_line(p, p + Vector2(s, 0), WALL, 0.7, true)
			if y == h - 1 or cells[i + w] == 1:
				ci.draw_line(p + Vector2(0, s), p + Vector2(s, s), WALL, 0.7, true)
			if x == 0 or cells[i - 1] == 1:
				ci.draw_line(p, p + Vector2(0, s), WALL, 0.7, true)
			if x == w - 1 or cells[i + 1] == 1:
				ci.draw_line(p + Vector2(s, 0), p + Vector2(s, s), WALL, 0.7, true)
			if cells[i] == 2:
				ci.draw_line(p + Vector2(0, 0.6), p + Vector2(s, 0.6), Color(0.75, 0.55, 0.38), 1.0, true)

	var to_map := func(world: Vector2) -> Vector2:
		return origin + (world / float(info.tile) - Vector2(rect.position)) * s

	# nomes das regiões: no meio da parte explorada, sem encavalar (a região atual tem prioridade)
	var here: String = Game.current_region
	var placed: Array[Rect2] = []
	var ordered: Array = info.regions.duplicate()
	ordered.sort_custom(func(a, b): return a.name == here and b.name != here)
	for r in ordered:
		var c = _region_centroid(r.rect, rect, cells, seen, w)
		if c == null:
			continue
		var pos: Vector2 = origin + (c as Vector2) * s
		var label: String = r.name.to_upper()
		var font := UIFonts.title(1)
		var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 6).x
		var box := Rect2(pos - Vector2(tw / 2.0 + 3, 5), Vector2(tw + 6, 10))
		var hit := not Rect2(Vector2.ZERO, size_px).encloses(box)   # não corta nomes na borda
		for other in placed:
			if other.intersects(box):
				hit = true
				break
		if hit:
			continue
		placed.append(box)
		var col := Ornament.BONE if r.name == here else Color(Ornament.DIM, 0.9)
		_text(label, pos, 6, col, font, ci)

	for g in get_tree().get_nodes_in_group("grave"):
		_cross_icon(ci, to_map.call(g.global_position) + Vector2(0, -3))
	if Game.has_cross():
		_death_icon(ci, to_map.call(Game.cross.position) + Vector2(0, -3))
	for item in get_tree().get_nodes_in_group("map_items"):
		var cell := Vector2i((item.global_position / float(info.tile)).floor()) - rect.position
		if cell.x >= 0 and cell.y >= 0 and cell.x < w and cell.y < h and seen[cell.y * w + cell.x] == 1:
			if item is Coffin:
				var lit_col := Color(1.0, 0.6, 0.3) if item.lit else Ornament.DIM
				ci.draw_rect(Rect2(to_map.call(item.global_position) - Vector2(3, 1.5), Vector2(6, 3)), lit_col)
				continue
			var gold: bool = item.get("part") != null and item.part.legendary
			Ornament.diamond(ci, to_map.call(item.global_position), 2.0, Ornament.GOLD if gold else Ornament.BONE, true)
	if Game.has_player():
		var pp: Vector2 = to_map.call(Game.player.global_position)
		var eye := EyeColor.visible_color(Game.player.eye_color())
		ci.draw_circle(pp, 2.4 + sin(_t * 5.0) * 0.5, eye)
		ci.draw_arc(pp, 5.0 + sin(_t * 5.0) * 0.8, 0, TAU, 24, Color(eye, 0.6), 0.6, true)


# Centro (em tiles, relativo ao mapa) das células vazias já vistas da região; null se nada visto
func _region_centroid(rr: Rect2i, rect: Rect2i, cells: PackedByteArray, seen: PackedByteArray, w: int):
	var sum := Vector2.ZERO
	var n := 0
	for y in range(rr.position.y, rr.end.y):
		for x in range(rr.position.x, rr.end.x):
			var lx := x - rect.position.x
			var ly := y - rect.position.y
			if lx < 0 or ly < 0 or lx >= w or ly >= rect.size.y:
				continue
			var i := ly * w + lx
			if seen[i] == 1 and cells[i] != 1:
				sum += Vector2(lx + 0.5, ly + 0.5)
				n += 1
	return sum / n if n > 0 else null


func _cross_icon(ci: CanvasItem, p: Vector2) -> void:
	ci.draw_line(p + Vector2(0, -3), p + Vector2(0, 3), Ornament.BONE, 0.8, true)
	ci.draw_line(p + Vector2(-2, -1), p + Vector2(2, -1), Ornament.BONE, 0.8, true)


func _death_icon(ci: CanvasItem, p: Vector2) -> void:
	ci.draw_line(p + Vector2(-2.2, -2.2), p + Vector2(2.2, 2.2), Ornament.RED, 0.9, true)
	ci.draw_line(p + Vector2(2.2, -2.2), p + Vector2(-2.2, 2.2), Ornament.RED, 0.9, true)
	ci.draw_arc(p, 3.6, 0, TAU, 20, Color(Ornament.RED, 0.6), 0.5, true)


func _text(txt: String, center: Vector2, size: int, color: Color, font: Font, ci: CanvasItem) -> void:
	var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	ci.draw_string(font, center - Vector2(w / 2.0, -size * 0.35), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
