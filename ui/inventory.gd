class_name InventoryPanel
extends Control
## Página OSSOS do menu (estilo da tela de amuletos do Hollow Knight).
##
##   [retrato]        EQUIPADO            [   ícone   ]
##   ( esqueleto )    (o) (o) (o)          NOME DO OSSO
##                    ─────◆─────          ────◆────
##   Dano      2      COLEÇÃO              bônus
##   Alcance 100%     Crânios  o o o o o   descrição...
##   ...              Colunas  o o o
##                    Braços   o o o       [J] equipar
##
## Todo osso pego vai para a coleção; equipe com J/Enter/clique quando quiser.
## Medidas em pixels da resolução base (480x270).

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
	BoneHealth.Bone.ARM: "Braço quebrado: bônus inativo, golpe curto e lento",
	BoneHealth.Bone.SPINE: "Coluna quebrada: bônus inativo, sem dash nem pulo duplo",
	BoneHealth.Bone.SKULL: "Crânio quebrado",
}

const PORTRAIT := Vector2(96, 92)
const PORTRAIT_R := 44.0
const MID_X := 255.0
const RIGHT_X := 398.0

var player: Player
var _preview: AnimatedSprite2D
var _glow: TextureRect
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


# ---------- CONSTRUÇÃO ----------

func _put(c: Control, pos: Vector2, w: float = 0.0) -> Control:
	c.position = pos
	if w > 0.0:
		c.size.x = w
		c.custom_minimum_size.x = w
	add_child(c)
	return c


func _build() -> void:
	# brilho atrás do retrato (cor dos olhos)
	var gt := GradientTexture2D.new()
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.28))
	g.set_color(1, Color(1, 1, 1, 0.0))
	gt.gradient = g
	_glow = TextureRect.new()
	_glow.texture = gt
	_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glow.size = Vector2(110, 110)
	_glow.position = PORTRAIT - _glow.size / 2.0
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_glow)

	_preview = AnimatedSprite2D.new()
	_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_preview.scale = Vector2(3, 3)
	_preview.position = PORTRAIT + Vector2(0, -4)
	add_child(_preview)

	_stat_names = UIFonts.label(UIFonts.body(), 9, Ornament.DIM)
	_put(_stat_names, Vector2(52, 148), 60)
	_stat_values = UIFonts.label(UIFonts.title(), 8, Ornament.BONE, HORIZONTAL_ALIGNMENT_RIGHT)
	_put(_stat_values, Vector2(92, 149), 50)

	# títulos das colunas
	var eq := UIFonts.label(UIFonts.title(3), 7, Ornament.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	eq.text = "EQUIPADO"
	_put(eq, Vector2(MID_X - 60, 38), 120)
	var col := UIFonts.label(UIFonts.title(3), 7, Ornament.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	col.text = "COLEÇÃO"
	_put(col, Vector2(MID_X - 60, 104), 120)

	# equipados
	for i in SLOTS.size():
		var bone: BoneHealth.Bone = SLOTS[i]
		var m := Medallion.new(15.0)
		m.position = Vector2(MID_X - 40 + i * 40, 66) - m.custom_minimum_size / 2.0
		m.pressed.connect(func(): _focus_part(player.loadout.get_part(bone)))
		m.focus_entered.connect(func(): _on_focus(player.loadout.get_part(bone)))
		add_child(m)
		_equipped[bone] = m
		var cap := UIFonts.label(UIFonts.italic(), 8, Ornament.DIM, HORIZONTAL_ALIGNMENT_CENTER)
		cap.text = SLOT_NAMES[bone]
		_put(cap, Vector2(MID_X - 40 + i * 40 - 20, 82), 40)

	# linhas da coleção
	for i in SLOTS.size():
		var bone: BoneHealth.Bone = SLOTS[i]
		var y := 120.0 + i * 27.0
		var lbl := UIFonts.label(UIFonts.italic(), 9, Ornament.DIM)
		lbl.text = ROW_NAMES[bone]
		_put(lbl, Vector2(176, y + 5), 40)
		var row := Control.new()
		row.position = Vector2(214, y)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(row)
		_rows[bone] = row

	# detalhe
	_detail_medal = Medallion.new(22.0)
	_detail_medal.focus_mode = Control.FOCUS_NONE
	_detail_medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_medal.position = Vector2(RIGHT_X, 62) - _detail_medal.custom_minimum_size / 2.0
	add_child(_detail_medal)
	_detail_name = UIFonts.label(UIFonts.title(1), 10, Ornament.BONE, HORIZONTAL_ALIGNMENT_CENTER)
	_detail_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_put(_detail_name, Vector2(RIGHT_X - 60, 90), 120)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_put(stack, Vector2(RIGHT_X - 60, 122), 120)
	_detail_bonus = UIFonts.label(UIFonts.body(), 9, Ornament.BONE, HORIZONTAL_ALIGNMENT_CENTER)
	_detail_bonus.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_bonus.custom_minimum_size.x = 120
	stack.add_child(_detail_bonus)
	_detail_desc = UIFonts.label(UIFonts.italic(), 9, Ornament.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_desc.custom_minimum_size.x = 120
	stack.add_child(_detail_desc)
	_detail_hint = UIFonts.label(UIFonts.title(2), 7, Ornament.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_detail_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_put(_detail_hint, Vector2(RIGHT_X - 60, 214), 120)


func _draw() -> void:
	Ornament.ring(self, PORTRAIT, PORTRAIT_R, Ornament.BONE)
	draw_line(PORTRAIT + Vector2(-26, 26), PORTRAIT + Vector2(26, 26), Color(Ornament.BONE, 0.35), 0.5, true)
	Ornament.divider(self, Vector2(96, 144), 44, Color(Ornament.BONE, 0.6))
	Ornament.divider(self, Vector2(MID_X, 50), 46, Color(Ornament.BONE, 0.5))
	Ornament.divider(self, Vector2(MID_X, 116), 46, Color(Ornament.BONE, 0.5))
	Ornament.divider(self, Vector2(RIGHT_X, 116), 46, Color(Ornament.BONE, 0.6))
	# colunas separadas por traços verticais leves
	for x in [166.0, 342.0]:
		draw_line(Vector2(x, 44), Vector2(x, 222), Color(Ornament.BONE, 0.12), 0.5, true)
		Ornament.diamond(self, Vector2(x, 133), 1.6, Color(Ornament.BONE, 0.4), true)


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
			m.position = Vector2(i * 24, 0)
			m.setup(part.get_icon(), 1, player.loadout.get_part(bone) == part, part.legendary, false,
				part.eye_color if bone == BoneHealth.Bone.SKULL else Color(0, 0, 0, 0))
			m.pressed.connect(equip_part.bind(part))
			m.focus_entered.connect(_on_focus.bind(part))
			row.add_child(m)
			_part_buttons[part] = m
	if had_focus and _part_buttons.has(keep):
		_part_buttons[keep].grab_focus()
	_show_detail(keep if keep else player.loadout.get_part(BoneHealth.Bone.SKULL))
	queue_redraw()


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
	_detail_name.text = part.display_name.to_upper()
	_detail_name.add_theme_color_override("font_color", Ornament.GOLD if part.legendary else Ornament.BONE)
	_detail_bonus.text = part.describe().replace(", ", "\n")
	_detail_desc.text = part.description
	if broken:
		_detail_hint.text = PENALTIES[part.slot]
		_detail_hint.add_theme_color_override("font_color", Ornament.RED)
	elif equipped:
		_detail_hint.text = "EQUIPADO"
		_detail_hint.add_theme_color_override("font_color", Ornament.BONE)
	else:
		_detail_hint.text = "J   EQUIPAR"
		_detail_hint.add_theme_color_override("font_color", Ornament.DIM)


func _pop(c: Control) -> void:
	c.pivot_offset = c.size / 2.0
	c.scale = Vector2(1.25, 1.25)
	var t := c.create_tween()
	t.tween_property(c, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
