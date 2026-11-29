extends Node
## Monta a fase a partir do desenho em texto (world/levels/ossuario.txt) e salva main.tscn.
##   godot --headless --path . -- --build-level
## O desenho é gerado por world/levels/design_ossuario.py (legenda lá).
## ATENÇÃO: sobrescreve main.tscn. Se você editar a fase no editor, não rode de novo
## (ou passe as mudanças para o desenho antes).

const TILE := 16
const LAYOUT := "res://world/levels/ossuario.txt"
const REGIONS := "res://world/levels/ossuario_regions.json"
const OUT_SCENE := "res://main.tscn"
const TILESET_PATH := "res://world/tiles/ossuario_tileset.tres"
const TILES_TEX := "res://art/world/tiles.png"

const PARTS := {
	"f": "femur_pesado", "m": "vertebras_mariposa", "a": "coluna_agil",
	"v": "cranio_vigia", "h": "cranio_faminto", "r": "cranio_reforcado",
	"k": "cranio_rei_caido", "S": "foice_ceifador",
}
const PLATFORM := [Vector2i(5, 0), Vector2i(6, 0), Vector2i(7, 0)]
const NO_COLLISION := [Vector2i(4, 2), Vector2i(5, 2)]

var rows: PackedStringArray
var rng := RandomNumberGenerator.new()
var root: Node2D


func _ready() -> void:
	_build.call_deferred()


func _build() -> void:
	rng.seed = 1234
	rows = FileAccess.get_file_as_string(LAYOUT).strip_edges(false, true).split("\n")
	var tileset := _make_tileset()

	root = Node2D.new()
	root.name = "Main"
	root.set_script(load("res://world/level.gd"))

	var cm := CanvasModulate.new()
	cm.name = "Escuridao"
	cm.color = Color(0.42, 0.39, 0.5)
	_add(cm)
	_add_parallax("FundoLonge", "res://art/world/bg_far.png", Vector2(0.15, 0.0), Color(1.6, 1.5, 1.8))
	_add_parallax("FundoMeio", "res://art/world/bg_mid.png", Vector2(0.4, 0.0), Color(1.3, 1.25, 1.4))

	var fundo := _layer("Fundo", tileset, -5)
	fundo.modulate = Color(0.85, 0.82, 0.92)
	fundo.collision_enabled = false
	var chao := _layer("Chao", tileset, 0)
	var detalhes := _layer("Detalhes", tileset, 0)
	detalhes.collision_enabled = false
	root.camera_bounds = chao
	root.ambient_motes = true

	var objects := Node2D.new()
	objects.name = "Objetos"
	_add(objects)

	var h := rows.size()
	var counts := {}
	for y in h:
		for x in rows[y].length():
			var ch := rows[y][x]
			var cell := Vector2i(x, y)
			if ch == "#":
				chao.set_cell(cell, 0, _solid_atlas(x, y))
				continue
			if _near_solid(x, y, 5 + (1 if rng.randf() < 0.5 else 0)):
				fundo.set_cell(cell, 0, _background_atlas())
			if ch == "=":
				chao.set_cell(cell, 0, _platform_atlas(x, y))
			elif ch == "." and _is_solid(x, y + 1) and not _is_solid(x, y):
				var n := rng.randf()
				if n < 0.07:
					detalhes.set_cell(cell, 0, Vector2i(4, 3))
				elif n < 0.12:
					detalhes.set_cell(cell, 0, Vector2i(5, 3))
			if ch == "." and _is_solid(x, y - 1) and rng.randf() < 0.07:
				for k in rng.randi_range(1, 3):
					if y + k - 1 < h and rows[y + k - 1][x] == ".":
						detalhes.set_cell(Vector2i(x, y + k - 1), 0, Vector2i(6, 3))
			_place_object(ch, x, y, objects, counts)

	_add_regions()

	var player: Node2D = load("res://player/player.tscn").instantiate()
	player.name = "Player"
	_add(player)
	var grave := root.find_child("Tumulo", true, false) as Node2D
	if grave:
		player.position = grave.position + Vector2(8, -10)

	var hud := CanvasLayer.new()
	hud.name = "HUD"
	hud.set_script(load("res://ui/hud.gd"))
	_add(hud)

	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, OUT_SCENE)
	print("BUILD_LEVEL: ", "ok" if err == OK else "erro %d" % err, " (%dx%d tiles)" % [rows[0].length(), h])
	root.free()
	get_tree().quit(0 if err == OK else 1)


# Regiões: Area2D (detecta o esqueleto) com o nome em metadado; o mapa e o título de área usam.
func _add_regions() -> void:
	var holder := Node2D.new()
	holder.name = "Regioes"
	_add(holder)
	var data = JSON.parse_string(FileAccess.get_file_as_string(REGIONS))
	for r in data:
		var rr: Array = r.rect
		var area := Area2D.new()
		area.name = String(r.name).replace(" ", "")
		area.collision_layer = 0
		area.collision_mask = Layers.bit(Layers.PLAYER)
		area.monitorable = false
		area.set_meta("region_name", r.name)
		area.position = Vector2(rr[0] + rr[2] / 2.0, rr[1] + rr[3] / 2.0) * TILE
		holder.add_child(area)
		area.owner = root
		area.add_to_group("map_region", true)
		var shape := CollisionShape2D.new()
		shape.name = "CollisionShape2D"
		var rect := RectangleShape2D.new()
		rect.size = Vector2(rr[2], rr[3]) * TILE
		shape.shape = rect
		area.add_child(shape)
		shape.owner = root


# ---------- tileset ----------

func _make_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, Layers.bit(Layers.WORLD))
	ts.set_physics_layer_collision_mask(0, 0)
	var src := TileSetAtlasSource.new()
	src.texture = load(TILES_TEX)
	src.texture_region_size = Vector2i(TILE, TILE)
	ts.add_source(src, 0)
	var half := TILE / 2.0
	for ty in 4:
		for tx in 8:
			var c := Vector2i(tx, ty)
			src.create_tile(c)
			if ty == 3 or c in NO_COLLISION:
				continue
			var data := src.get_tile_data(c, 0)
			data.add_collision_polygon(0)
			if c in PLATFORM:
				data.set_collision_polygon_points(0, 0, PackedVector2Array([
					Vector2(-half, -half), Vector2(half, -half), Vector2(half, -half + 5), Vector2(-half, -half + 5)]))
				data.set_collision_polygon_one_way(0, 0, true)
			else:
				data.set_collision_polygon_points(0, 0, PackedVector2Array([
					Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)]))
	ResourceSaver.save(ts, TILESET_PATH)
	return load(TILESET_PATH)


func _layer(layer_name: String, ts: TileSet, z: int) -> TileMapLayer:
	var l := TileMapLayer.new()
	l.name = layer_name
	l.tile_set = ts
	l.z_index = z
	_add(l)
	return l


func _add_parallax(node_name: String, tex_path: String, scroll: Vector2, tint: Color) -> void:
	var p := Parallax2D.new()
	p.name = node_name
	p.scroll_scale = scroll
	var tex: Texture2D = load(tex_path)
	p.repeat_size = Vector2(tex.get_width(), 0)
	p.repeat_times = 4
	p.z_index = -10
	_add(p)
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.modulate = tint
	p.add_child(s)
	s.owner = root


# ---------- escolha de tiles ----------

func _is_solid(x: int, y: int) -> bool:
	if y < 0 or y >= rows.size() or x < 0 or x >= rows[y].length():
		return true
	return rows[y][x] == "#"


func _solid_atlas(x: int, y: int) -> Vector2i:
	var up := _is_solid(x, y - 1)
	var dn := _is_solid(x, y + 1)
	var l := _is_solid(x - 1, y)
	var r := _is_solid(x + 1, y)
	if not up:
		if not dn and not l and not r:
			return Vector2i(7, 2)
		if not l and not r:
			return Vector2i(4, 0)
		if not l:
			return Vector2i(0, 0)
		if not r:
			return Vector2i(3, 0)
		return Vector2i(2, 0) if rng.randf() < 0.12 else Vector2i(1, 0)
	if not dn:
		if not l and not r:
			return Vector2i(6, 2)
		if not l:
			return Vector2i(0, 2)
		if not r:
			return Vector2i(3, 2)
		return Vector2i(2, 2) if rng.randf() < 0.3 else Vector2i(1, 2)
	if not l and not r:
		return Vector2i(6, 1)
	if not l:
		return Vector2i(0, 1)
	if not r:
		return Vector2i(3, 1)
	var n := rng.randf()
	if n < 0.04:
		return Vector2i(2, 1)
	if n < 0.12:
		return Vector2i(4, 1)
	if n < 0.18:
		return Vector2i(5, 1)
	if n < 0.32:
		return Vector2i(7, 1)
	return Vector2i(1, 1)


# A parede de fundo só aparece perto das pedras; no meio da caverna aberta
# fica o vazio e dá para ver o fundo em parallax (profundidade).
func _near_solid(x: int, y: int, radius: int) -> bool:
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			if abs(dx) + abs(dy) <= radius + 1 and _is_solid(x + dx, y + dy):
				return true
	return false


func _platform_atlas(x: int, y: int) -> Vector2i:
	var l := x > 0 and rows[y][x - 1] == "="
	var r := x + 1 < rows[y].length() and rows[y][x + 1] == "="
	if not l:
		return PLATFORM[0]
	if not r:
		return PLATFORM[2]
	return PLATFORM[1]


func _background_atlas() -> Vector2i:
	var n := rng.randf()
	if n < 0.07:
		return Vector2i(2, 3)
	if n < 0.10:
		return Vector2i(3, 3)
	if n < 0.12:
		return Vector2i(7, 3)
	if n < 0.42:
		return Vector2i(1, 3)
	return Vector2i(0, 3)


# ---------- objetos ----------

func _place_object(ch: String, x: int, y: int, parent: Node, counts: Dictionary) -> void:
	var center := Vector2(x * TILE + TILE / 2.0, y * TILE + TILE / 2.0)
	var ground := Vector2(x * TILE + TILE / 2.0, (y + 1) * TILE)
	counts[ch] = counts.get(ch, 0) + 1
	var n: int = counts[ch]
	match ch:
		"G":
			_instance("res://world/grave.tscn", "Tumulo", ground, root)
		"D":
			_instance("res://props/training_dummy.tscn", "Boneco_%d" % n, ground, parent)
		"^":
			_instance("res://world/spikes.tscn", "Espinho_%d" % n, ground, parent)
		"c":
			_instance("res://world/candle.tscn", "Vela_%d" % n, ground, parent)
		"R":
			var p := _pickup("Costela_%d" % n, center + Vector2(0, -4), parent)
			p.kind = 1
		_:
			if PARTS.has(ch):
				var p := _pickup("Osso_%s" % PARTS[ch], center + Vector2(0, -4), parent)
				p.part = load("res://player/parts/%s.tres" % PARTS[ch])


func _instance(path: String, node_name: String, pos: Vector2, parent: Node) -> Node2D:
	var n: Node2D = load(path).instantiate()
	n.name = node_name
	n.position = pos
	parent.add_child(n)
	n.owner = root
	return n


func _pickup(node_name: String, pos: Vector2, parent: Node) -> Area2D:
	var a := Area2D.new()
	a.name = node_name
	a.set_script(load("res://props/pickup.gd"))
	a.position = pos
	parent.add_child(a)
	a.owner = root
	return a


func _add(n: Node) -> void:
	root.add_child(n)
	n.owner = root
