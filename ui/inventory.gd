class_name InventoryPanel
extends Control
## Página OSSOS do menu de pausa.
## À esquerda o esqueleto num nicho de catacumba (com velas), no meio os encaixes
## (equipados e coleção), à direita a placa com o osso selecionado.
## Todo osso pego vai para a coleção; equipe com J/Enter/clique quando quiser.
## Medidas em pixels da resolução base (480x270).

const NICHE := preload("res://art/menu/niche.png")
const CANDLE := preload("res://art/world/candle.png")
const PLAQUE := preload("res://art/menu/plaque.png")

const SLOTS := [BoneHealth.Bone.SKULL, BoneHealth.Bone.SPINE, BoneHealth.Bone.ARM]
const ROW_NAMES := {
	BoneHealth.Bone.SKULL: "Crânios",
	BoneHealth.Bone.SPINE: "Colunas",
	BoneHealth.Bone.ARM: "Braços",
}
const SLOT_NAMES := {
	BoneHealth.Bone.SKULL: "crânio",
	BoneHealth.Bone.SPINE: "coluna",
	BoneHealth.Bone.ARM: "braço",
}
const PENALTIES := {
	BoneHealth.Bone.ARM: "Braço quebrado: o bônus não vale e o golpe fica curto e lento.",
	BoneHealth.Bone.SPINE: "Coluna quebrada: o bônus não vale, sem dash nem pulo duplo.",
	BoneHealth.Bone.SKULL: "Crânio quebrado.",
}

const NICHE_POS := Vector2(22, 36)
const MID_X := 150.0
const PLAQUE_RECT := Rect2(340, 34, 118, 212)

var player: Player
var _preview: AnimatedSprite2D
var _glow: TextureRect
var _candles: Array[Sprite2D] = []
var _candle_t := 0.0
var _stat_names: Label
var _stat_values: Label
var _equipped := {}        # Bone -> Medallion
var _rows := {}            # Bone -> Control
var _part_buttons := {}    # BodyPart -> Medallion
var _detail_medal: Medallion
var _detail_name: Label
var _detail_bonus: Label
var _detail_desc: Label
var _detail_hint: Label
var _focused: BodyPart
var _quiet := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func bind(p: Player) -> void:
	player = p


## Chamado pelo menu quando a página aparece.
func on_shown() -> void:
	refresh()
	var start: BodyPart = player.loadout.get_part(BoneHealth.Bone.SKULL) if player else null
	if start and _part_buttons.has(start):
		_quiet = true
		_part_buttons[start].grab_focus()
		_quiet = false


## Equipa um osso da coleção (também usado pelos testes).
func equip_part(part: BodyPart) -> void:
	if player == null or part == null or not Game.owns(part):
		return
	if player.loadout.get_part(part.slot) != part:
		player.loadout.equip(part)
		Sfx.play(&"ui_equip", 0.0, 0.03)
	_quiet = true
	refresh()
	_quiet = false
	_pop(_equipped[part.slot])


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_candle_t += delta
	for i in _candles.size():
		_candles[i].frame = int(_candle_t * 8.0 + i * 1.3) % 3


# ---------- CONSTRUÇÃO ----------

func _put(c: Control, pos: Vector2, w: float = 0.0) -> Control:
	c.position = pos
	if w > 0.0:
		c.size.x = w
		c.custom_minimum_size.x = w
	add_child(c)
	return c


func _tex(t: Texture2D, pos: Vector2) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.position = pos
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


func _radial(color: Color, size: Vector2, center: Vector2) -> TextureRect:
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	var g := Gradient.new()
	g.set_color(0, color)
	g.set_color(1, Color(color, 0.0))
	gt.gradient = g
	var r := TextureRect.new()
	r.texture = gt
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.size = size
	r.position = center - size / 2.0
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	return r


func _heading(text: String, pos: Vector2, line_to: float) -> void:
	var l := UIFonts.label(UIFonts.title(1), 9, Ornament.BONE)
	l.text = text
	_put(l, pos)
	var line := ColorRect.new()
	var w := UIFonts.title(1).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	line.position = pos + Vector2(w + 6, 7)
	line.size = Vector2(line_to - pos.x - w - 6, 1)
	line.color = Color(Ornament.BONE, 0.16)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(line)


func _build() -> void:
	# nicho com o esqueleto, brilho na cor dos olhos e duas velas
	var niche := _tex(NICHE, NICHE_POS)
	niche.modulate = Color(0.78, 0.76, 0.84)
	var floor_y := NICHE_POS.y + 128
	_glow = _radial(Color(1, 1, 1, 0.3), Vector2(96, 96), Vector2(NICHE_POS.x + 56, floor_y - 30))
	for x in [NICHE_POS.x + 9, NICHE_POS.x + 103]:
		_radial(Color(1.0, 0.7, 0.4, 0.22), Vector2(44, 44), Vector2(x, floor_y - 12))
		var c := Sprite2D.new()
		c.texture = CANDLE
		c.hframes = 3
		c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		c.position = Vector2(x, floor_y - 8)
		add_child(c)
		_candles.append(c)
	_preview = AnimatedSprite2D.new()
	_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_preview.scale = Vector2(2, 2)
	_preview.position = Vector2(NICHE_POS.x + 56, floor_y - 20)
	add_child(_preview)

	_stat_names = UIFonts.label(UIFonts.body(), 9, Ornament.DIM)
	_put(_stat_names, Vector2(26, 192), 70)
	_stat_values = UIFonts.label(UIFonts.title(), 8, Ornament.BONE, HORIZONTAL_ALIGNMENT_RIGHT)
	_put(_stat_values, Vector2(80, 193), 52)

	# encaixes equipados
	_heading("Equipado", Vector2(MID_X, 34), 330)
	for i in SLOTS.size():
		var bone: BoneHealth.Bone = SLOTS[i]
		var m := Medallion.new(15.0)
		m.position = Vector2(MID_X + i * 46, 48)
		m.pressed.connect(func(): _focus_part(player.loadout.get_part(bone)))
		m.focus_entered.connect(func(): _on_focus(player.loadout.get_part(bone)))
		add_child(m)
		_equipped[bone] = m
		var cap := UIFonts.label(UIFonts.italic(), 8, Ornament.DIM, HORIZONTAL_ALIGNMENT_CENTER)
		cap.text = SLOT_NAMES[bone]
		_put(cap, Vector2(MID_X + i * 46 - 7, 84), 50)

	# coleção
	_heading("Coleção", Vector2(MID_X, 102), 330)
	for i in SLOTS.size():
		var bone: BoneHealth.Bone = SLOTS[i]
		var y := 118.0 + i * 30.0
		var lbl := UIFonts.label(UIFonts.body(), 9, Ornament.DIM)
		lbl.text = ROW_NAMES[bone]
		_put(lbl, Vector2(MID_X, y + 6), 44)
		var row := Control.new()
		row.position = Vector2(MID_X + 46, y)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(row)
		_rows[bone] = row

	# placa de descrição
	var plaque := NinePatchRect.new()
	plaque.texture = PLAQUE
	plaque.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for side in ["left", "top", "right", "bottom"]:
		plaque.set("patch_margin_" + side, 6)
	plaque.position = PLAQUE_RECT.position
	plaque.size = PLAQUE_RECT.size
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(plaque)
	var px := PLAQUE_RECT.position.x + 10
	var pw := PLAQUE_RECT.size.x - 20
	_detail_medal = Medallion.new(22.0)
	_detail_medal.focus_mode = Control.FOCUS_NONE
	_detail_medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_medal.position = Vector2(px - 2, PLAQUE_RECT.position.y + 10)
	add_child(_detail_medal)
	_detail_name = UIFonts.label(UIFonts.title(), 9, Ornament.BONE)
	_detail_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_put(_detail_name, Vector2(px, PLAQUE_RECT.position.y + 66), pw)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 7)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(stack, Vector2(px, PLAQUE_RECT.position.y + 96), pw)
	_detail_bonus = UIFonts.label(UIFonts.body(), 9, Ornament.BONE)
	_detail_bonus.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_bonus.custom_minimum_size.x = pw
	stack.add_child(_detail_bonus)
	_detail_desc = UIFonts.label(UIFonts.italic(), 9, Ornament.DIM)
	_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_desc.custom_minimum_size.x = pw
	stack.add_child(_detail_desc)
	_detail_hint = UIFonts.label(UIFonts.body(), 8, Ornament.DIM)
	_detail_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_put(_detail_hint, Vector2(px, PLAQUE_RECT.end.y - 26), pw)


# ---------- ATUALIZAÇÃO ----------

func refresh() -> void:
	if player == null:
		return
	var eye := player.eye_color()
	_preview.sprite_frames = player.sprite.sprite_frames
	if _preview.animation != &"idle" or not _preview.is_playing():
		_preview.play(&"idle")
	EyeColor.apply(_preview, eye)
	_glow.modulate = EyeColor.visible_color(eye)

	var reach := player._reach() / player.hitbox_offset
	var spd := player._speed() / player.speed
	_stat_names.text = "Dano\nAlcance\nVelocidade\nPulos\nCostelas"
	_stat_values.text = "%d\n%d%%\n%d%%\n%d\n%d/%d" % [player._damage(), roundi(reach * 100.0),
		roundi(spd * 100.0), 1 + player._max_air_jumps(), player.bones.ribs, player.bones.max_ribs]

	for bone in SLOTS:
		var part: BodyPart = player.loadout.get_part(bone)
		_equipped[bone].setup(part.get_icon(), 1, true, part.legendary, not player.bones.is_intact(bone),
			part.eye_color if bone == BoneHealth.Bone.SKULL else Color(0, 0, 0, 0))

	var keep := _focused
	var had_focus: bool = keep != null and _part_buttons.has(keep) and _part_buttons[keep].has_focus()
	_part_buttons.clear()
	for bone in SLOTS:
		var row: Control = _rows[bone]
		for c in row.get_children():
			row.remove_child(c)
			c.queue_free()
		var parts := Game.owned_for_slot(bone)
		for i in parts.size():
			var part: BodyPart = parts[i]
			var m := Medallion.new(11.0)
			m.position = Vector2(i * 28, 0)
			m.setup(part.get_icon(), 1, player.loadout.get_part(bone) == part, part.legendary, false,
				part.eye_color if bone == BoneHealth.Bone.SKULL else Color(0, 0, 0, 0))
			m.pressed.connect(equip_part.bind(part))
			m.focus_entered.connect(_on_focus.bind(part))
			row.add_child(m)
			_part_buttons[part] = m
	if had_focus and _part_buttons.has(keep):
		_part_buttons[keep].grab_focus()
	_show_detail(keep if keep else player.loadout.get_part(BoneHealth.Bone.SKULL))


func _focus_part(part: BodyPart) -> void:
	if _part_buttons.has(part):
		_part_buttons[part].grab_focus()


func _on_focus(part: BodyPart) -> void:
	_focused = part
	_show_detail(part)
	if not _quiet and is_visible_in_tree():
		Sfx.play(&"ui_move", -4.0, 0.08)


func _show_detail(part: BodyPart) -> void:
	if part == null or player == null:
		return
	var equipped := player.loadout.get_part(part.slot) == part
	var broken := equipped and not player.bones.is_intact(part.slot)
	_detail_medal.setup(part.get_icon(), 2, equipped, part.legendary, broken,
		part.eye_color if part.slot == BoneHealth.Bone.SKULL else Color(0, 0, 0, 0))
	_detail_name.text = part.display_name
	_detail_name.add_theme_color_override("font_color", Ornament.GOLD if part.legendary else Ornament.BONE)
	var lines := PackedStringArray()
	for b in part.describe().split(", "):
		lines.append(b if b == "sem bônus" else "+ " + b)
	if part.spell != &"":
		lines.append("Magia [K]: %s — %s" % [part.spell_name, part.spell_description])
	_detail_bonus.text = "\n".join(lines)
	_detail_desc.text = part.description
	if broken:
		_detail_hint.text = PENALTIES[part.slot]
		_detail_hint.add_theme_color_override("font_color", Ornament.RED)
	elif equipped:
		_detail_hint.text = "Equipado."
		_detail_hint.add_theme_color_override("font_color", Ornament.DIM)
	else:
		_detail_hint.text = "J para equipar."
		_detail_hint.add_theme_color_override("font_color", Ornament.DIM)


func _pop(c: Control) -> void:
	c.pivot_offset = c.size / 2.0
	c.scale = Vector2(1.2, 1.2)
	var t := c.create_tween()
	t.tween_property(c, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
