class_name PauseMenu
extends Control
## Menu de pausa em tela cheia, desenhado com as mesmas peças do mundo:
## parede de tijolos da catacumba ao fundo, nicho, encaixes de pedra, cantoneiras de osso.
## Abas OSSOS e MAPA (Q/E troca).  Tab -> OSSOS  ·  M -> MAPA  ·  Esc fecha.

const TABS := ["Ossos", "Mapa"]
const BRICKS := preload("res://art/menu/bricks.png")
const KEYCAP := preload("res://art/menu/keycap.png")
const RIB := preload("res://art/hud/rib.png")
const RIB_EMPTY := preload("res://art/hud/rib_empty.png")
const SHARD := preload("res://art/hud/shard.png")

var tab := 0
var ossos: InventoryPanel
var mapa: MapPage
var cursor: SelectionCursor
var _tab_labels: Array[Label] = []
var _tab_line: ColorRect
var _ribs: HBoxContainer
var _fragments: Label
var _hints: HBoxContainer
var _tween: Tween
var _closing := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build()
	get_viewport().gui_focus_changed.connect(_on_focus_changed)


func bind(p: Player) -> void:
	ossos.bind(p)


func is_open() -> bool:
	return visible and not _closing


func toggle(which: int) -> void:
	if not is_open():
		open(which)
	elif tab == which:
		close()
	else:
		_set_tab(which, true)


func open(which: int) -> void:
	if Game.is_respawning() or not Game.has_player() or Game.player.is_dead() \
			or Game.player.state == Player.State.CUTSCENE:
		return
	_closing = false
	visible = true
	get_tree().paused = true
	_set_tab(which, false)
	Sfx.play(&"ui_open", 0.0, 0.0)
	Sfx.duck_music(-6.0, 0.3)
	if _tween:
		_tween.kill()
	modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.2).set_ease(Tween.EASE_OUT)


func close() -> void:
	if not visible or _closing:
		return
	_closing = true
	get_tree().paused = false
	Sfx.play(&"ui_close", 0.0, 0.0)
	Sfx.restore_music(0.4)
	var f := get_viewport().gui_get_focus_owner()
	if f and is_ancestor_of(f):
		f.release_focus()
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 0.0, 0.14)
	_tween.tween_callback(func():
		visible = false
		_closing = false)


func switch(dir: int) -> void:
	_set_tab(posmod(tab + dir, TABS.size()), true)


func _set_tab(which: int, with_sound: bool) -> void:
	tab = which
	ossos.visible = tab == 0
	mapa.visible = tab == 1
	for i in _tab_labels.size():
		_tab_labels[i].add_theme_color_override("font_color", Ornament.BONE if i == tab else Color(Ornament.DIM, 0.75))
	var active := _tab_labels[tab]
	_tab_line.position = Vector2(active.position.x, active.position.y + 15)
	_tab_line.size.x = UIFonts.title(1).get_string_size(active.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	if tab == 0:
		ossos.on_shown()
		cursor.visible = true
		var f := get_viewport().gui_get_focus_owner()
		if f and is_ancestor_of(f):
			cursor.move_to(f, true)
	else:
		var f := get_viewport().gui_get_focus_owner()
		if f and is_ancestor_of(f):
			f.release_focus()
		cursor.visible = false
		mapa.refresh()
	if with_sound:
		Sfx.play(&"ui_move", -2.0, 0.0)
	_refresh_top()
	_refresh_hints()


func _on_focus_changed(c: Control) -> void:
	if visible and tab == 0 and is_ancestor_of(c):
		cursor.move_to(c)


# ---------- CONSTRUÇÃO ----------

func _build() -> void:
	var bg := TextureRect.new()
	bg.texture = BRICKS
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.stretch_mode = TextureRect.STRETCH_TILE
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.modulate = Color(0.5, 0.46, 0.56)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# escurece: bem nas bordas, menos no meio
	var vt := GradientTexture2D.new()
	vt.fill = GradientTexture2D.FILL_RADIAL
	vt.fill_from = Vector2(0.5, 0.45)
	vt.fill_to = Vector2(1.05, 1.05)
	var vg := Gradient.new()
	vg.set_color(0, Color(0.02, 0.015, 0.03, 0.72))
	vg.set_color(1, Color(0.0, 0.0, 0.0, 0.97))
	vt.gradient = vg
	var shade := TextureRect.new()
	shade.texture = vt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var motes := CPUParticles2D.new()
	motes.amount = 18
	motes.lifetime = 10.0
	motes.preprocess = 10.0
	motes.position = Vector2(240, 280)
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(250, 10)
	motes.direction = Vector2.UP
	motes.spread = 14.0
	motes.gravity = Vector2.ZERO
	motes.initial_velocity_min = 8.0
	motes.initial_velocity_max = 20.0
	motes.color = Color(0.9, 0.86, 0.8, 0.18)
	add_child(motes)

	ossos = InventoryPanel.new()
	add_child(ossos)
	mapa = MapPage.new()
	add_child(mapa)

	# abas no canto, com as teclas desenhadas
	var x := 24.0
	add_child(_keycap("Q", Vector2(x, 10)))
	x += 20
	for i in TABS.size():
		var l := UIFonts.label(UIFonts.title(1), 11, Ornament.DIM)
		l.text = TABS[i]
		l.position = Vector2(x, 8)
		add_child(l)
		_tab_labels.append(l)
		x += UIFonts.title(1).get_string_size(TABS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 16
	add_child(_keycap("E", Vector2(x - 4, 10)))
	_tab_line = ColorRect.new()
	_tab_line.color = Color(Ornament.BONE, 0.8)
	_tab_line.size = Vector2(10, 1)
	_tab_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tab_line)
	var rule := ColorRect.new()
	rule.color = Color(Ornament.BONE, 0.12)
	rule.position = Vector2(22, 27)
	rule.size = Vector2(436, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rule)

	# costelas e fragmentos no canto de cima
	_ribs = HBoxContainer.new()
	_ribs.add_theme_constant_override("separation", 0)
	_ribs.position = Vector2(360, 8)
	_ribs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ribs)
	var shard := TextureRect.new()
	shard.texture = SHARD
	shard.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shard.position = Vector2(424, 11)
	add_child(shard)
	_fragments = UIFonts.label(UIFonts.title(), 9, Ornament.BONE)
	_fragments.position = Vector2(435, 8)
	add_child(_fragments)

	_hints = HBoxContainer.new()
	_hints.add_theme_constant_override("separation", 5)
	_hints.position = Vector2(24, 252)
	_hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hints)

	cursor = SelectionCursor.new()
	add_child(cursor)


# Teclinha desenhada com a letra por cima
func _keycap(text: String, pos: Vector2) -> Control:
	var cap := NinePatchRect.new()
	cap.texture = KEYCAP
	cap.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for side in ["left", "top", "right", "bottom"]:
		cap.set("patch_margin_" + side, 4)
	var l := UIFonts.label(UIFonts.title(), 7, Ornament.BONE, HORIZONTAL_ALIGNMENT_CENTER)
	l.text = text
	var w := maxf(14.0, UIFonts.title().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x + 8)
	cap.custom_minimum_size = Vector2(w, 13)
	cap.size = cap.custom_minimum_size
	cap.position = pos
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.size = Vector2(w, 13)
	l.position = Vector2(0, 1)
	cap.add_child(l)
	return cap


func _refresh_top() -> void:
	for c in _ribs.get_children():
		_ribs.remove_child(c)
		c.queue_free()
	if Game.has_player():
		var b := Game.player.bones
		for i in b.max_ribs:
			var t := TextureRect.new()
			t.texture = RIB if i < b.ribs else RIB_EMPTY
			t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_ribs.add_child(t)
		_ribs.position.x = 416 - b.max_ribs * 9
	_fragments.text = str(Game.fragments)


func _refresh_hints() -> void:
	for c in _hints.get_children():
		_hints.remove_child(c)
		c.queue_free()
	var pairs := [["←→", "escolher"], ["J", "equipar"], ["Tab", "fechar"]] if tab == 0 else [["M", "fechar"]]
	for p in pairs:
		_hints.add_child(_keycap(p[0], Vector2.ZERO))
		var l := UIFonts.label(UIFonts.body(), 9, Color(Ornament.DIM, 0.95))
		l.text = p[1] + "   "
		_hints.add_child(l)
