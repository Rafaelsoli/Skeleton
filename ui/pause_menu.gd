class_name PauseMenu
extends Control
## Menu de pausa em tela cheia, no espírito do Hollow Knight:
## fundo escuro com vinheta e poeira, faixas ornamentadas em traço fino,
## abas OSSOS e MAPA (Q/E troca), cursor de colchetes que desliza entre os itens.
##   Tab -> abre/fecha em OSSOS   ·   M -> abre/fecha no MAPA   ·   Esc fecha

const TABS := ["OSSOS", "MAPA"]
const RIB := preload("res://art/hud/rib.png")
const RIB_EMPTY := preload("res://art/hud/rib_empty.png")
const SHARD := preload("res://art/hud/shard.png")

var tab := 0
var ossos: InventoryPanel
var mapa: MapPage
var cursor: SelectionCursor
var _tab_labels: Array[Label] = []
var _ribs: HBoxContainer
var _fragments: Label
var _hint: Label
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
	if Game.is_respawning() or not Game.has_player() or Game.player.is_dead():
		return
	_closing = false
	visible = true
	get_tree().paused = true
	_set_tab(which, false)
	_refresh_footer()
	Sfx.play(&"ui_open", 0.0, 0.0)
	Sfx.duck_music(-6.0, 0.3)
	if _tween:
		_tween.kill()
	modulate.a = 0.0
	position.y = 6
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "modulate:a", 1.0, 0.22)
	_tween.tween_property(self, "position:y", 0.0, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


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
		_tab_labels[i].add_theme_color_override("font_color", Ornament.BONE if i == tab else Color(Ornament.DIM, 0.7))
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
	_refresh_footer()
	queue_redraw()


func _on_focus_changed(c: Control) -> void:
	if visible and tab == 0 and is_ancestor_of(c):
		cursor.move_to(c)


# ---------- CONSTRUÇÃO ----------

func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.015, 0.012, 0.022, 0.93)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var vt := GradientTexture2D.new()
	vt.fill = GradientTexture2D.FILL_RADIAL
	vt.fill_from = Vector2(0.5, 0.5)
	vt.fill_to = Vector2(1.0, 1.0)
	var vg := Gradient.new()
	vg.set_color(0, Color(0.12, 0.1, 0.16, 0.5))
	vg.set_color(1, Color(0, 0, 0, 0.0))
	vt.gradient = vg
	var glow := TextureRect.new()
	glow.texture = vt
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)

	var motes := CPUParticles2D.new()
	motes.amount = 26
	motes.lifetime = 9.0
	motes.preprocess = 9.0
	motes.position = Vector2(240, 280)
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(250, 10)
	motes.direction = Vector2.UP
	motes.spread = 12.0
	motes.gravity = Vector2.ZERO
	motes.initial_velocity_min = 10.0
	motes.initial_velocity_max = 26.0
	motes.scale_amount_min = 0.6
	motes.scale_amount_max = 1.4
	motes.color = Color(0.9, 0.86, 0.8, 0.22)
	add_child(motes)

	ossos = InventoryPanel.new()
	add_child(ossos)
	mapa = MapPage.new()
	add_child(mapa)

	for i in TABS.size():
		var l := UIFonts.label(UIFonts.title(4), 10, Ornament.DIM, HORIZONTAL_ALIGNMENT_CENTER)
		l.text = TABS[i]
		l.position = Vector2(150 + i * 120, 7)
		l.size.x = 60
		add_child(l)
		_tab_labels.append(l)
	for k in [["Q", 118.0], ["E", 362.0]]:
		var l := UIFonts.label(UIFonts.title(), 7, Color(Ornament.DIM, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
		l.text = k[0]
		l.position = Vector2(k[1] - 5, 10)
		l.size.x = 10
		add_child(l)

	_ribs = HBoxContainer.new()
	_ribs.add_theme_constant_override("separation", 0)
	_ribs.position = Vector2(30, 251)
	_ribs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ribs)
	var shard := TextureRect.new()
	shard.texture = SHARD
	shard.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shard.position = Vector2(104, 254)
	add_child(shard)
	_fragments = UIFonts.label(UIFonts.title(), 9, Ornament.BONE)
	_fragments.position = Vector2(116, 251)
	add_child(_fragments)
	_hint = UIFonts.label(UIFonts.italic(), 8, Color(Ornament.DIM, 0.9), HORIZONTAL_ALIGNMENT_RIGHT)
	_hint.position = Vector2(250, 252)
	_hint.size.x = 200
	add_child(_hint)

	cursor = SelectionCursor.new()
	add_child(cursor)


func _refresh_footer() -> void:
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
	_fragments.text = str(Game.fragments)
	_hint.text = "setas  escolher   ·   J  equipar   ·   Q E  abas   ·   Tab  fechar" if tab == 0 \
		else "Q E  abas   ·   M  fechar"


func _draw() -> void:
	var c := Ornament.BONE
	Ornament.band(self, 26, 20, 460, c, 1.0)
	Ornament.band(self, 244, 20, 460, c, -1.0)
	Ornament.corner(self, Vector2(8, 8), 1, 1, Color(c, 0.6))
	Ornament.corner(self, Vector2(472, 8), -1, 1, Color(c, 0.6))
	Ornament.corner(self, Vector2(8, 262), 1, -1, Color(c, 0.6))
	Ornament.corner(self, Vector2(472, 262), -1, -1, Color(c, 0.6))
	# losango sob a aba ativa e caixinhas das teclas Q/E
	Ornament.diamond(self, Vector2(180 + tab * 120, 22), 1.8, c, true)
	for x in [118.0, 362.0]:
		Ornament.diamond(self, Vector2(x, 14), 6.0, Color(c, 0.45))
