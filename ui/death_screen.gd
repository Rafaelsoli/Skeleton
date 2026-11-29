class_name DeathScreen
extends CanvasLayer
## Tela de morte: escurece, mostra o crânio rachado e "DESFEITO", e depois some
## enquanto o esqueleto sai do túmulo. Criada pelo autoload Game (sobrevive ao recarregar a cena).

const SKULL := preload("res://art/hud/skull_broken.png")
const BONE := Color("e8e0cc")
const GREY := Color("8a8494")

var _black: ColorRect
var _skull: TextureRect
var _title: Label
var _subtitle: Label


func _init() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_black = ColorRect.new()
	_black.color = Color(0.02, 0.015, 0.025, 0.0)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 6)
	_black.add_child(box)

	_skull = TextureRect.new()
	_skull.texture = SKULL
	_skull.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_skull.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_skull.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_skull.custom_minimum_size = SKULL.get_size() * 3
	_skull.pivot_offset = _skull.custom_minimum_size / 2.0
	box.add_child(_skull)


	_title = Label.new()
	_title.text = "DESFEITO"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_override("font", UIFonts.title_bold(8))
	_title.add_theme_font_size_override("font_size", 30)
	_title.add_theme_color_override("font_color", BONE)
	box.add_child(_title)

	_subtitle = Label.new()
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.add_theme_font_override("font", UIFonts.italic())
	_subtitle.add_theme_font_size_override("font_size", 11)
	_subtitle.add_theme_color_override("font_color", GREY)
	box.add_child(_subtitle)

	visible = false


func _tween() -> Tween:
	return create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_ignore_time_scale(true)


func fade_in(lost_fragments: int) -> void:
	if lost_fragments > 0:
		_subtitle.text = "%d fragmentos ficaram presos à cruz." % lost_fragments
	else:
		_subtitle.text = "Uma cruz marca onde você caiu."
	for n in [_skull, _title, _subtitle]:
		n.modulate.a = 0.0
	_skull.scale = Vector2(1.4, 1.4)
	visible = true
	Sfx.duck_music(-20.0, 0.8)
	Sfx.play(&"death_sting", -2.0, 0.0)

	var t := _tween()
	t.tween_property(_black, "color:a", 1.0, 0.7)
	t.tween_property(_skull, "modulate:a", 1.0, 0.25)
	t.parallel().tween_property(_skull, "scale", Vector2.ONE, 0.35) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_title, "modulate:a", 1.0, 0.5)
	t.tween_property(_subtitle, "modulate:a", 1.0, 0.4)
	t.tween_interval(1.3)
	await t.finished


func fade_out() -> void:
	Sfx.restore_music(2.0)
	var t := _tween()
	t.tween_property(_skull, "modulate:a", 0.0, 0.3)
	t.parallel().tween_property(_title, "modulate:a", 0.0, 0.3)
	t.parallel().tween_property(_subtitle, "modulate:a", 0.0, 0.3)
	t.tween_property(_black, "color:a", 0.0, 0.9)
	t.tween_callback(hide)
