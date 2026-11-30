class_name ChapelBell
extends Node2D
## Sino da torre da capela: bata nele com o golpe e ele balança e toca (assusta os corvos).
## Não dá brasa (não é inimigo) mas o golpe "pega" nele.

const TEX := preload("res://art/cemetery/bell.png")

var _sprite: Sprite2D
var _swing := 0.0
var _swing_vel := 0.0
var _cooldown := 0.0


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = TEX
	_sprite.centered = false
	_sprite.offset = Vector2(-12, 0)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	var hb := Hurtbox.new()
	hb.takes_damage = false
	hb.pogo = true
	hb.collision_layer = Layers.bit(Layers.ENEMY_HURTBOX)
	hb.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(18, 16)
	shape.shape = rect
	shape.position = Vector2(0, 12)
	hb.add_child(shape)
	add_child(hb)
	hb.touched.connect(_on_hit)


func _process(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_swing_vel += (-_swing * 30.0 - _swing_vel * 1.2) * delta
	_swing += _swing_vel * delta
	_sprite.rotation = _swing


func _on_hit(hitbox: Hitbox) -> void:
	if _cooldown > 0.0:
		return
	_cooldown = 0.4
	_swing_vel += 3.0 * signf(global_position.x - hitbox.global_position.x + 0.01)
	Sfx.play(&"bell", 0.0, 0.0)
	if Game.has_player():
		Game.player.camera.shake(1.5, 0.3)
	for c in get_tree().get_nodes_in_group("crow"):
		if c.global_position.distance_to(global_position) < 400.0:
			c.fly_away(global_position.x)
