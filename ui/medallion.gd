class_name Medallion
extends Button
## Espaço redondo de um osso (como os amuletos do Hollow Knight).
## O cursor de colchetes do menu mostra a seleção; aqui só o anel muda.

var radius := 12.0
var equipped := false
var legendary := false
var broken := false
var _icon: TextureRect
var _icon_scale := 1


func _init(r: float = 12.0) -> void:
	radius = r
	custom_minimum_size = Vector2(r * 2.0 + 2.0, r * 2.0 + 2.0)
	focus_mode = Control.FOCUS_ALL
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		add_theme_stylebox_override(st, StyleBoxEmpty.new())
	_icon = TextureRect.new()
	_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_SCALE
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_icon)
	mouse_entered.connect(grab_focus)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	resized.connect(_place_icon)


func setup(tex: Texture2D, icon_scale: int, is_equipped: bool, is_legendary: bool, is_broken: bool, eye: Color) -> void:
	equipped = is_equipped
	legendary = is_legendary
	broken = is_broken
	_icon_scale = icon_scale
	_icon.texture = tex
	EyeColor.apply(_icon, eye)
	_icon.modulate = Color.WHITE if (equipped or legendary) else Color(0.72, 0.7, 0.76)
	if broken:
		_icon.modulate = Color(1, 0.5, 0.5)
	_place_icon()
	queue_redraw()


func _place_icon() -> void:
	if _icon.texture == null:
		return
	_icon.size = _icon.texture.get_size() * _icon_scale
	_icon.position = ((size - _icon.size) / 2.0).round()


func _draw() -> void:
	var c := size / 2.0
	var ring := Ornament.GOLD if legendary else Ornament.BONE
	var lit := equipped or has_focus()
	draw_circle(c, radius, Color(0.035, 0.03, 0.05, 0.95))
	if has_focus():
		draw_circle(c, radius - 1.0, Color(ring, 0.08))
	draw_arc(c, radius, 0, TAU, 64, Color(ring, 1.0 if lit else 0.45), 0.7, true)
	if equipped:
		draw_arc(c, radius - 2.4, 0, TAU, 64, Color(ring, 0.45), 0.45, true)
		Ornament.diamond(self, c + Vector2(0, radius), 1.6, ring, true)
	if legendary:
		for k in 4:
			Ornament.diamond(self, c + Vector2.from_angle(k * PI / 2.0 + PI / 4.0) * radius, 1.3, ring, true)
	if broken:
		draw_line(c + Vector2(-radius * 0.55, -radius * 0.55), c + Vector2(radius * 0.55, radius * 0.55), Color(Ornament.RED, 0.8), 0.7, true)
