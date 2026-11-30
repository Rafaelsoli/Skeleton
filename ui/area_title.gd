class_name AreaTitle
extends Control
## Nome da região na tela quando você a descobre (como no Hollow Knight).

var _label: Label
var _sub: Label
var _line_alpha := 0.0
var _tween: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sub = UIFonts.label(UIFonts.italic(), 9, Ornament.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_sub.position = Vector2(140, 48)
	_sub.size.x = 200
	_sub.text = "Ossuário"
	add_child(_sub)
	_label = UIFonts.label(UIFonts.title_bold(4), 18, Ornament.BONE, HORIZONTAL_ALIGNMENT_CENTER)
	_label.position = Vector2(40, 60)
	_label.size.x = 400
	add_child(_label)
	modulate.a = 0.0


func show_title(title: String, subtitle: String = "Ossuário") -> void:
	_label.text = title.to_upper()
	_sub.text = subtitle
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.8)
	_tween.tween_interval(2.2)
	_tween.tween_property(self, "modulate:a", 0.0, 1.2)


func _draw() -> void:
	Ornament.divider(self, Vector2(240, 88), 90, Color(Ornament.BONE, 0.8))
	Ornament.curl(self, Vector2(240 - 96, 88), 5.0, -1.0, 1.0, Color(Ornament.BONE, 0.6))
	Ornament.curl(self, Vector2(240 + 96, 88), 5.0, 1.0, 1.0, Color(Ornament.BONE, 0.6))
