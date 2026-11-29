class_name SelectionCursor
extends Control
## Colchetes que deslizam até o item selecionado e "respiram" (como no Hollow Knight).

var color := Color("e8e0cc")
var _target := Rect2()
var _shown := Rect2()
var _t := 0.0
var _has_target := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func move_to(c: Control, snap := false) -> void:
	_target = Rect2(c.global_position - global_position, c.size).grow(3.0)
	if snap or not _has_target:
		_shown = _target
	_has_target = true
	visible = true


func _process(delta: float) -> void:
	if not visible or not _has_target:
		return
	_t += delta
	var k := 1.0 - exp(-22.0 * delta)
	_shown.position = _shown.position.lerp(_target.position, k)
	_shown.size = _shown.size.lerp(_target.size, k)
	queue_redraw()


func _draw() -> void:
	if not _has_target:
		return
	var g := 1.2 + sin(_t * 4.0) * 1.0
	var r := _shown.grow(g)
	var l := minf(6.0, r.size.x * 0.3)
	var w := 0.8
	for corner in [[r.position, 1, 1], [Vector2(r.end.x, r.position.y), -1, 1], [Vector2(r.position.x, r.end.y), 1, -1], [r.end, -1, -1]]:
		var p: Vector2 = corner[0]
		draw_line(p, p + Vector2(l * corner[1], 0), color, w, true)
		draw_line(p, p + Vector2(0, l * corner[2]), color, w, true)
