extends CanvasLayer
## HUD no estilo Hollow Knight (montada por código: basta anexar a um CanvasLayer).
##
##   ╭───╮
##   │ ☠ │ )))))          <- costelas = "máscaras" (vitalidade)
##   ╰───╯ ───────────
##         [coluna][braço]  ◆ 12   <- ossos e fragmentos (a "geo" do jogo)
##
## Tab abre o inventário (ui/inventory.gd) com o esqueleto e as partes equipadas.
## Medidas em pixels da resolução base (480x270).

const TEX := {
	"vessel": preload("res://art/hud/vessel.png"),
	"skull": preload("res://art/hud/skull.png"),
	"skull_broken": preload("res://art/hud/skull_broken.png"),
	"spine": preload("res://art/hud/spine.png"),
	"spine_broken": preload("res://art/hud/spine_broken.png"),
	"arm": preload("res://art/hud/arm.png"),
	"arm_broken": preload("res://art/hud/arm_broken.png"),
	"rib": preload("res://art/hud/rib.png"),
	"rib_empty": preload("res://art/hud/rib_empty.png"),
	"shard": preload("res://art/hud/shard.png"),
	"bar": preload("res://art/hud/bar.png"),
}

const BONE_TEX := {
	BoneHealth.Bone.SKULL: "skull",
	BoneHealth.Bone.SPINE: "spine",
	BoneHealth.Bone.ARM: "arm",
}

const PENALTIES := {
	BoneHealth.Bone.ARM: "Golpe curto e lento",
	BoneHealth.Bone.SPINE: "Sem dash, pulo e passo menores",
	BoneHealth.Bone.SKULL: "",
}

const BONE_COLOR := Color("e8e0cc")
const DIM_COLOR := Color("8a8494")
const RED := Color("c26a6a")
const OUTLINE := Color(0.05, 0.04, 0.05)

var player: Player
var icons := {}          # Bone -> TextureRect
var ribs_row: HBoxContainer
var ember: TextureRect
var fragments_label: Label
var _shown_fragments := 0.0
var _fragments_tween: Tween
var _last_ribs := -1
var _toast_queue: Array[BodyPart] = []
var _toast_busy := false

var inventory: InventoryPanel   ## página OSSOS do menu (atalho; os testes usam)
var menu: PauseMenu
var area_title: AreaTitle
var skull_icon: TextureRect
var _glow_gradient: Gradient


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # o inventário funciona com o jogo pausado
	_build_hud()
	area_title = AreaTitle.new()
	add_child(area_title)
	menu = PauseMenu.new()
	add_child(menu)
	inventory = menu.ossos
	Game.region_discovered.connect(area_title.show_title)
	Game.player_spawned.connect(_bind_player)
	Game.fragments_changed.connect(_on_fragments_changed)
	Game.part_collected.connect(_show_toast)
	_shown_fragments = Game.fragments
	fragments_label.text = str(Game.fragments)
	if Game.has_player():
		_bind_player(Game.player)


func _bind_player(p: Player) -> void:
	player = p
	p.bones.bone_broken.connect(_on_bone_broken)
	p.bones.bone_restored.connect(func(_b): _refresh_bones())
	p.bones.ribs_changed.connect(_refresh_ribs)
	p.loadout.part_changed.connect(func(_s, _p): _refresh_eyes(); _refresh_inventory())
	menu.bind(p)
	_refresh_eyes()
	_last_ribs = -1
	_refresh_bones()
	_refresh_ribs(p.bones.ribs, p.bones.max_ribs)


func _process(_delta: float) -> void:
	_hud_root.visible = menu == null or not menu.visible


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory"):
		menu.toggle(0)
	elif event.is_action_pressed("map"):
		menu.toggle(1)
	elif menu.visible and event.is_action_pressed("ui_cancel"):
		menu.close()
	elif menu.is_open() and event.is_action_pressed("tab_left"):
		menu.switch(-1)
	elif menu.is_open() and event.is_action_pressed("tab_right"):
		menu.switch(1)
	else:
		return
	get_viewport().set_input_as_handled()


# ---------- CONSTRUÇÃO ----------

func _icon(tex: Texture2D, scale_factor: int = 1) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = tex.get_size() * scale_factor
	r.size = r.custom_minimum_size
	r.pivot_offset = r.custom_minimum_size / 2.0
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _label(size: int, color: Color = BONE_COLOR) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", OUTLINE)
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


var _hud_root: Control


func _build_hud() -> void:
	var root := Control.new()
	_hud_root = root
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# brasa pulsando atrás do crânio
	var glow := GradientTexture2D.new()
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(0.5, 0.0)
	glow.width = 24
	glow.height = 24
	var grad := Gradient.new()
	grad.set_color(0, Color(0.9, 0.25, 0.15, 0.55))
	grad.set_color(1, Color(0.9, 0.25, 0.15, 0.0))
	glow.gradient = grad
	_glow_gradient = grad
	ember = _icon(glow)
	ember.position = Vector2(16, 18)
	root.add_child(ember)
	var pulse := ember.create_tween().set_loops()
	pulse.tween_property(ember, "modulate:a", 0.45, 1.2).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(ember, "modulate:a", 1.0, 1.2).set_trans(Tween.TRANS_SINE)

	var vessel := _icon(TEX.vessel)
	vessel.position = Vector2(8, 4)
	root.add_child(vessel)

	var skull := _icon(TEX.skull)
	skull.position = Vector2(20, 19)
	root.add_child(skull)
	icons[BoneHealth.Bone.SKULL] = skull
	skull_icon = skull

	# linha ornamental que sai do vaso (como no HK)
	var bar := _icon(TEX.bar)
	bar.position = Vector2(44, 21)
	root.add_child(bar)

	# costelas (máscaras)
	ribs_row = HBoxContainer.new()
	ribs_row.position = Vector2(47, 6)
	ribs_row.add_theme_constant_override("separation", 0)
	ribs_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(ribs_row)

	# ossos (coluna e braço) embaixo da linha
	var spine := _icon(TEX.spine)
	spine.position = Vector2(48, 27)
	root.add_child(spine)
	icons[BoneHealth.Bone.SPINE] = spine
	var arm := _icon(TEX.arm)
	arm.position = Vector2(60, 30)
	root.add_child(arm)
	icons[BoneHealth.Bone.ARM] = arm

	# fragmentos (a "geo")
	var shard := _icon(TEX.shard)
	shard.position = Vector2(80, 30)
	root.add_child(shard)
	fragments_label = _label(10)
	fragments_label.position = Vector2(91, 26)
	root.add_child(fragments_label)

	var hint := _label(7, DIM_COLOR)
	hint.text = "[Tab] ossos   [M] mapa"
	hint.position = Vector2(48, 43)
	hint.modulate.a = 0.6
	root.add_child(hint)


# ---------- ATUALIZAÇÃO ----------

# Crânio da HUD e a brasa do vaso acompanham a cor dos olhos
func _refresh_eyes() -> void:
	var eye := player.eye_color()
	EyeColor.apply(skull_icon, eye)
	var c := EyeColor.visible_color(eye)
	_glow_gradient.set_color(0, Color(c.r, c.g, c.b, 0.55))
	_glow_gradient.set_color(1, Color(c.r, c.g, c.b, 0.0))


func _refresh_bones() -> void:
	if player == null:
		return
	for bone in BONE_TEX:
		var ok := player.bones.is_intact(bone)
		icons[bone].texture = TEX[BONE_TEX[bone] + ("" if ok else "_broken")]
	ember.visible = player.bones.is_intact(BoneHealth.Bone.SKULL)
	_refresh_inventory()


func _refresh_ribs(current: int, maximum: int) -> void:
	for c in ribs_row.get_children():
		ribs_row.remove_child(c)
		c.queue_free()
	for i in range(maximum):
		var full := i < current
		var r := _icon(TEX.rib if full else TEX.rib_empty)
		ribs_row.add_child(r)
		if _last_ribs >= 0:
			if not full and i < _last_ribs:
				_shatter(r)          # acabou de perder essa
			elif full and i >= _last_ribs:
				_pop(r, Color(2, 2, 2))   # acabou de ganhar
	_last_ribs = current
	_refresh_inventory()


func _on_bone_broken(bone: BoneHealth.Bone) -> void:
	_refresh_bones()
	_pop(icons[bone], Color(3, 1, 1))


func _on_fragments_changed(value: int) -> void:
	if _fragments_tween:
		_fragments_tween.kill()
	# conta subindo/descendo, como a geo do HK
	_fragments_tween = create_tween()
	_fragments_tween.tween_method(_set_shown_fragments, _shown_fragments, float(value), 0.4)
	_refresh_inventory()


func _set_shown_fragments(v: float) -> void:
	_shown_fragments = v
	fragments_label.text = str(roundi(v))


func _refresh_inventory() -> void:
	if menu and menu.is_open() and menu.tab == 0:
		inventory.refresh()


func _toggle_inventory() -> void:
	menu.toggle(0)


# ---------- AVISO DE OSSO NOVO ----------

# Avisos entram em fila (pegar vários ossos seguidos não empilha um em cima do outro)
func _show_toast(part: BodyPart) -> void:
	_toast_queue.append(part)
	if not _toast_busy:
		_next_toast()


func _next_toast() -> void:
	if _toast_queue.is_empty():
		_toast_busy = false
		return
	_toast_busy = true
	var part: BodyPart = _toast_queue.pop_front()
	var frame := NinePatchRect.new()
	frame.texture = preload("res://art/hud/frame_slot_gold.png") if part.legendary \
		else preload("res://art/hud/frame_slot.png")
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for side in ["left", "top", "right", "bottom"]:
		frame.set("patch_margin_" + side, 5)
	frame.size = Vector2(190, 36)
	var screen := get_viewport().get_visible_rect().size
	var target_y := screen.y - frame.size.y - 14
	frame.position = Vector2((screen.x - frame.size.x) / 2.0, screen.y + 4)
	add_child(frame)

	var icon := TextureRect.new()
	icon.texture = part.get_icon()
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.position = Vector2(6, 6)
	icon.size = Vector2(24, 24)
	EyeColor.apply(icon, part.eye_color if part.slot == BoneHealth.Bone.SKULL else Color(0, 0, 0, 0))
	frame.add_child(icon)

	var head := _label(6, Color("ecc060") if part.legendary else DIM_COLOR)
	head.text = "OSSO LENDÁRIO" if part.legendary else "NOVO OSSO"
	head.position = Vector2(36, 3)
	frame.add_child(head)
	var name_label := _label(9)
	name_label.text = part.display_name
	name_label.position = Vector2(36, 11)
	frame.add_child(name_label)
	var hint := _label(6, DIM_COLOR)
	hint.text = "[Tab] para equipar"
	hint.position = Vector2(118, 24)
	frame.add_child(hint)

	var t := frame.create_tween()
	t.tween_property(frame, "position:y", target_y, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(2.2 if _toast_queue.is_empty() else 1.2)
	t.tween_property(frame, "modulate:a", 0.0, 0.3)
	t.tween_callback(frame.queue_free)
	t.tween_callback(_next_toast)


# ---------- EFEITOS ----------

# Pisca e "pula" de tamanho
func _pop(icon: Control, flash: Color) -> void:
	icon.modulate = flash
	icon.scale = Vector2(1.4, 1.4)
	var t := icon.create_tween().set_parallel(true)
	t.tween_property(icon, "modulate", Color.WHITE, 0.35)
	t.tween_property(icon, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# A costela perdida se parte: uma cópia cai girando e some
func _shatter(icon: Control) -> void:
	var piece := _icon(TEX.rib)
	piece.modulate = Color(2.5, 0.7, 0.7)
	piece.top_level = true
	add_child(piece)
	await get_tree().process_frame
	if not is_instance_valid(icon):
		piece.queue_free()
		return
	piece.global_position = icon.global_position
	var t := piece.create_tween().set_parallel(true)
	t.tween_property(piece, "position:y", piece.position.y + 22.0, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(piece, "position:x", piece.position.x + randf_range(-6.0, 6.0), 0.5)
	t.tween_property(piece, "rotation", randf_range(-1.5, 1.5), 0.5)
	t.tween_property(piece, "modulate:a", 0.0, 0.5)
	t.chain().tween_callback(piece.queue_free)
