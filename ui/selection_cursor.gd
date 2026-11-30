class_name SelectionCursor
extends Control
## Cantoneiras de osso (art/menu/cursor_corner.png) que deslizam até o item selecionado
## e "respiram" 1 pixel, como o cursor do Hollow Knight, mas no traço do jogo.

const CORNER := preload("res://art/menu/cursor_corner.png")

var _corners: Array[TextureRect] = []
var _target := Rect2()
var _shown := Rect2()
var _t := 0.0
var _has_target := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 4:
		var c := TextureRect.new()
		c.texture = CORNER
		c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		c.flip_h = i % 2 == 1
		c.flip_v = i >= 2
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
		_corners.append(c)


func move_to(c: Control, snap := false) -> void:
	_target = Rect2(c.global_position - global_position, c.size).grow(2.0)
	if snap or not _has_target:
		_shown = _target
	_has_target = true
	visible = true


func _process(delta: float) -> void:
	if not visible or not _has_target:
		return
	_t += delta
	var k := 1.0 - exp(-20.0 * delta)
	_shown.position = _shown.position.lerp(_target.position, k)
	_shown.size = _shown.size.lerp(_target.size, k)
	var g := 1.0 if fmod(_t, 1.0) < 0.5 else 0.0   # respira em passos de pixel
	var r := _shown.grow(g)
	var s := CORNER.get_size()
	_corners[0].position = r.position.round()
	_corners[1].position = (Vector2(r.end.x - s.x, r.position.y)).round()
	_corners[2].position = (Vector2(r.position.x, r.end.y - s.y)).round()
	_corners[3].position = (r.end - s).round()
