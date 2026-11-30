class_name Crow
extends Node2D
## Corvo pousado: bica o chão de vez em quando e sai voando (grasnando) quando o esqueleto chega perto.
## Volta quando a cena recarrega (morte/descanso).

const TEX := preload("res://art/cemetery/crow.png")
const SCARE_DISTANCE := 56.0

var _sprite: Sprite2D
var _t := 0.0
var _peck := 0.0
var _flying := false
var _vel := Vector2.ZERO


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = TEX
	_sprite.hframes = 6
	_sprite.offset = Vector2(0, -6)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.flip_h = randf() < 0.5
	add_child(_sprite)
	z_index = 1
	add_to_group("crow")
	_peck = randf_range(0.5, 3.0)


func _process(delta: float) -> void:
	_t += delta
	if _flying:
		_sprite.frame = 2 + int(_t * 14.0) % 4
		_vel.y -= 60.0 * delta
		position += _vel * delta
		modulate.a -= delta * 0.35
		if modulate.a <= 0.0:
			queue_free()
		return
	_peck -= delta
	_sprite.frame = 1 if _peck < 0.0 and _peck > -0.25 else 0
	if _peck < -0.25:
		_peck = randf_range(1.0, 4.0)
	if Game.has_player() and Game.player.global_position.distance_to(global_position) < SCARE_DISTANCE:
		fly_away(Game.player.global_position.x)


func fly_away(from_x: float) -> void:
	if _flying:
		return
	_flying = true
	_t = 0.0
	var dir := 1.0 if global_position.x >= from_x else -1.0
	_sprite.flip_h = dir < 0.0
	_vel = Vector2(dir * randf_range(70.0, 110.0), randf_range(-90.0, -60.0))
	Sfx.play(&"crow_flap", -8.0)
	if randf() < 0.6:
		Sfx.play(&"crow_caw", -10.0)
