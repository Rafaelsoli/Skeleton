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
var ember_fill: EmberVessel
var pips: Array[TextureRect] = []
var _vignette: ColorRect
var _vignette_mat: ShaderMaterial
var _low_health := false
var _vignette_strength := 0.0
var _heartbeat_t := 0.0
var _shake := 0.0
var _gleam_t := 3.0
var _ember_value := 0

const VIGNETTE_SHADER := """
shader_type canvas_item;
uniform float strength = 0.0;
uniform vec4 tint : source_color = vec4(0.55, 0.05, 0.06, 1.0);
void fragment() {
	vec2 uv = UV - 0.5;
	uv.x *= 1.6;
	float d = length(uv);
	float v = smoothstep(0.35, 0.95, d);
	COLOR = vec4(tint.rgb, v * strength);
}
"""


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
	Game.rib_gained.connect(_on_rib_gained)
	Game.rested.connect(_on_rested)
	_shown_fragments = Game.fragments
	fragments_label.text = str(Game.fragments)
	if Game.has_player():
		_bind_player(Game.player)


func _bind_player(p: Player) -> void:
	player = p
	p.bones.bone_broken.connect(_on_bone_broken)
	p.bones.bone_restored.connect(func(_b): _refresh_bones())
	p.bones.ribs_changed.connect(_refresh_ribs)
	p.loadout.part_changed.connect(func(_s, _p): _refresh_eyes(); _refresh_inventory(); _refresh_ember(p.ember, false))
	p.ember_changed.connect(func(v, _m): _refresh_ember(v, true))
	menu.bind(p)
	_refresh_eyes()
	_last_ribs = -1
	_refresh_bones()
	_refresh_ribs(p.bones.ribs, p.bones.max_ribs)
	_ember_value = p.ember
	_refresh_ember(p.ember, false)
	_intro()


func _process(delta: float) -> void:
	_hud_root.visible = menu == null or not menu.visible
	# tremidinha da HUD ao levar dano
	_shake = maxf(_shake - delta * 3.0, 0.0)
	_hud_root.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)).round() * ceilf(_shake * 3.0) if _shake > 0.0 else Vector2.ZERO
	_tick_low_health(delta)
	_tick_gleam(delta)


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

	# brasa (energia das magias) em "líquido" dentro do vaso
	ember_fill = EmberVessel.new()
	ember_fill.position = Vector2(16, 14)
	root.add_child(ember_fill)

	# cargas de magia (3 losangos embaixo do vaso)
	for i in 3:
		var pip := _icon(preload("res://art/hud/pip.png"))
		pip.position = Vector2(19 + i * 7, 43)
		root.add_child(pip)
		pips.append(pip)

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

	# vinheta vermelha com 1 costela só (o coração bate)
	_vignette = ColorRect.new()
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vignette_mat = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = VIGNETTE_SHADER
	_vignette_mat.shader = sh
	_vignette.material = _vignette_mat
	root.add_child(_vignette)
	root.move_child(_vignette, 0)

	var hint := _label(7, DIM_COLOR)
	hint.text = "[K] magia   [Tab] ossos   [M] mapa"
	hint.position = Vector2(48, 43)
	hint.modulate.a = 0.6
	root.add_child(hint)


# ---------- ATUALIZAÇÃO ----------

# Crânio da HUD e a brasa do vaso acompanham a cor dos olhos
func _refresh_eyes() -> void:
	var eye := player.eye_color()
	EyeColor.apply(skull_icon, eye)
	var c := EyeColor.visible_color(eye)
	ember_fill.color = c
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
	if _last_ribs >= 0 and current < _last_ribs:
		_shake = 1.0
	_last_ribs = current
	_low_health = current == 1 and maximum > 1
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


# ---------- BRASA / MAGIA ----------

func _refresh_ember(value: int, animate: bool) -> void:
	if player == null:
		return
	var can := player.current_spell() != &"" and player.bones.is_intact(BoneHealth.Bone.ARM)
	var gained := value > _ember_value
	ember_fill.set_level(float(value) / player.ember_max, animate and gained)
	ember_fill.modulate.a = 1.0 if can else 0.35
	var charges := value / player.spell_cost
	var old_charges := _ember_value / player.spell_cost
	for i in pips.size():
		var lit := i < charges and can
		pips[i].modulate = Color(EyeColor.visible_color(player.eye_color()).lerp(Color.WHITE, 0.35)) if lit else Color(0.35, 0.33, 0.4, 0.8)
		if animate and lit and i >= old_charges:
			_pop(pips[i], Color(3, 3, 3))
	if animate and value < _ember_value:
		_pop(ember_fill, Color(1.8, 1.8, 1.8))
	_ember_value = value


# ---------- VIDA BAIXA / BRILHOS ----------

func _tick_low_health(delta: float) -> void:
	var target := 0.0
	if _low_health and player != null and not player.is_dead():
		_heartbeat_t -= delta
		if _heartbeat_t <= 0.0:
			_heartbeat_t = 1.15
			Sfx.play(&"heartbeat", -8.0, 0.0)
			var row := ribs_row.get_children()
			if not row.is_empty():
				_pop(row[0], Color(2.2, 0.8, 0.8))
		# pulsa junto com a batida
		target = 0.35 + 0.25 * pow(maxf(_heartbeat_t - 0.75, 0.0) / 0.4, 2.0)
	else:
		_heartbeat_t = 0.0
	_vignette_strength = lerpf(_vignette_strength, target, 1.0 - exp(-delta * 8.0))
	_vignette_mat.set_shader_parameter("strength", _vignette_strength)


# De vez em quando um brilho corre pelas costelas cheias
func _tick_gleam(delta: float) -> void:
	_gleam_t -= delta
	if _gleam_t > 0.0 or player == null:
		return
	_gleam_t = randf_range(4.5, 7.0)
	var i := 0
	for r in ribs_row.get_children():
		if (r as TextureRect).texture != TEX.rib:
			break
		var t := r.create_tween()
		t.tween_interval(i * 0.06)
		t.tween_property(r, "modulate", Color(1.7, 1.6, 1.4), 0.08)
		t.tween_property(r, "modulate", Color.WHITE, 0.25)
		i += 1


# HUD entra montando: vaso cai, costelas aparecem uma a uma
func _intro() -> void:
	_hud_root.modulate.a = 0.0
	var t := _hud_root.create_tween()
	t.tween_interval(0.15)
	t.tween_property(_hud_root, "modulate:a", 1.0, 0.35)
	var k := 0
	for r in ribs_row.get_children():
		r.modulate.a = 0.0
		var rt := r.create_tween()
		rt.tween_interval(0.3 + k * 0.07)
		rt.tween_property(r, "modulate:a", 1.0, 0.12)
		k += 1


# Descansou num caixão: título na 1ª fogueira, depois só um "jogo salvo" discreto
func _on_rested(first_time: bool) -> void:
	_refresh_ember(player.ember if player else 0, false)
	if first_time:
		area_title.show_title("Fogueira Acesa", "Aqui você renasce. O jogo foi salvo.")
		return
	var l := _label(8, BONE_COLOR)
	l.text = "jogo salvo"
	l.add_theme_font_override("font", UIFonts.italic())
	var screen := get_viewport().get_visible_rect().size
	l.position = Vector2(screen.x - 70, screen.y - 22)
	l.modulate.a = 0.0
	add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "modulate:a", 0.9, 0.3)
	t.tween_interval(1.4)
	t.tween_property(l, "modulate:a", 0.0, 0.6)
	t.tween_callback(l.queue_free)


# Costela nova tirada de uma ossada: festa na HUD
func _on_rib_gained(_new_max: int) -> void:
	area_title.show_title("Costela Nova", "Um esqueleto esquecido te emprestou o peito")
	await get_tree().process_frame
	var row := ribs_row.get_children()
	if row.is_empty():
		return
	var last: Control = row[row.size() - 1]
	var halo := _icon(LightTex.radial())
	halo.custom_minimum_size = Vector2(22, 22)
	halo.size = halo.custom_minimum_size
	halo.pivot_offset = halo.size / 2.0
	halo.top_level = true
	halo.modulate = Color(1.0, 0.85, 0.55, 0.0)
	add_child(halo)
	halo.global_position = last.global_position + last.size / 2.0 - halo.size / 2.0
	var t := halo.create_tween()
	t.tween_property(halo, "modulate:a", 0.9, 0.15)
	t.parallel().tween_property(halo, "scale", Vector2(1.4, 1.4), 0.6)
	t.tween_property(halo, "modulate:a", 0.0, 0.6)
	t.tween_callback(halo.queue_free)
	last.modulate = Color(3, 2.6, 2)
	last.scale = Vector2(2, 2)
	var lt := last.create_tween().set_parallel(true)
	lt.tween_property(last, "modulate", Color.WHITE, 0.9)
	lt.tween_property(last, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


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
