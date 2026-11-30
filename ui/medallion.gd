class_name Medallion
extends Button
## Encaixe de pedra onde fica um osso (art/menu/socket_*.png).
## O cursor de cantoneiras do menu mostra a seleção; aqui só o encaixe muda de cor:
## pedra (na coleção) · osso com brasa (equipado) · ouro (lendário).

const SOCKETS := {
	26: {"plain": preload("res://art/menu/socket_plain.png"), "equipped": preload("res://art/menu/socket_equipped.png"), "gold": preload("res://art/menu/socket_gold.png")},
	36: {"plain": preload("res://art/menu/socket_plain_big.png"), "equipped": preload("res://art/menu/socket_equipped_big.png"), "gold": preload("res://art/menu/socket_gold_big.png")},
	50: {"plain": preload("res://art/menu/socket_plain_huge.png"), "equipped": preload("res://art/menu/socket_equipped_huge.png"), "gold": preload("res://art/menu/socket_gold_huge.png")},
}

var radius := 12.0
var equipped := false
var legendary := false
var broken := false
var _size := 26
var _socket: TextureRect
var _icon: TextureRect
var _icon_scale := 1


func _init(r: float = 12.0) -> void:
	radius = r
	_size = 26 if r < 13.0 else (36 if r < 20.0 else 50)
	custom_minimum_size = Vector2(_size, _size)
	size = custom_minimum_size
	focus_mode = Control.FOCUS_ALL
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		add_theme_stylebox_override(st, StyleBoxEmpty.new())
	_socket = _rect()
	_socket.size = Vector2(_size, _size)
	add_child(_socket)
	_icon = _rect()
	add_child(_icon)
	mouse_entered.connect(grab_focus)
	focus_entered.connect(_update_look)
	focus_exited.connect(_update_look)


func _rect() -> TextureRect:
	var t := TextureRect.new()
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func setup(tex: Texture2D, icon_scale: int, is_equipped: bool, is_legendary: bool, is_broken: bool, eye: Color) -> void:
	equipped = is_equipped
	legendary = is_legendary
	broken = is_broken
	_icon_scale = icon_scale
	var kind := "gold" if legendary else ("equipped" if equipped else "plain")
	_socket.texture = SOCKETS[_size][kind]
	_icon.texture = tex
	EyeColor.apply(_icon, eye)
	if tex:
		_icon.size = tex.get_size() * _icon_scale
		_icon.position = ((Vector2(_size, _size) - _icon.size) / 2.0).floor()
	_update_look()


func _update_look() -> void:
	var tint := Color.WHITE if (equipped or legendary or has_focus()) else Color(0.66, 0.64, 0.7)
	if broken:
		tint = Color(1.0, 0.5, 0.48)
	_icon.modulate = tint
	_socket.modulate = Color(1.15, 1.12, 1.1) if has_focus() else Color.WHITE
